# gdlint:disable=max-public-methods
extends Node

## The game's state and rules. Abilities call these functions instead of changing state themselves,
## and everyone else hears about it through [EventBus].

## Everyone in the game, in seat order. Dead and departed players stay in the list.
var players: Array[PlayerState] = []
var phase: StringName = Phases.SETUP
var night_number := 0
## Tonight, or the night that just ended while it's day.
var night := Night.new()
## Today, or the day that just ended while it's night.
var day := Day.new()
## Every day so far, in order. The last one is [member day].
var days: Array[Day] = []
var winner: StringName = Winners.NONE
## Whose role everyone knows, once the game is over (ST-15).
var revealed: Array[PlayerState] = []
var timer := PhaseTimer.new()
var game_log := GameLog.new()

## Every role that could be in this game, whether or not anyone has it.
var script_roles: Array[RoleDef] = []

## The Storyteller's answers while [History] runs an action. Null otherwise, and then
## [member storyteller] and [member form_filler] answer instead.
var answers: Answers
## Answers [method choose]. Called with the options and a [ChoiceReasons] id, returns one option.
var storyteller: Callable
## Answers [method tell]. Called with the [InfoForm] and changes its picks.
var form_filler: Callable


func _init() -> void:
	reset()


func _ready() -> void:
	add_child(timer)
	add_child(game_log)


## Clears the game. The Storyteller's answers and the phase lengths go back to the defaults.
func reset() -> void:
	_clear()
	timer.stop()
	timer.durations = Phases.DEFAULT_SECONDS.duplicate()


## Everything except the timer, which runs in real time.
func _clear() -> void:
	# Disconnect old abilities first, so they don't react to the next game
	for p in players:
		p.ability.stop_listening()
		# They hold on to each other, so neither would ever be freed
		p.ability = null

	players.clear()
	script_roles.clear()
	phase = Phases.SETUP
	game_log.clear()
	night_number = 0
	night = Night.new()
	day = Day.new()
	days.clear()
	winner = Winners.NONE
	revealed.clear()
	storyteller = _first_option
	form_filler = _keep_default


## Starts a new game with one player per entry of [param roles], in seat order.
## Without [param p_script_roles], the script is every role in the game's data.
func setup(roles: Array[RoleDef], p_script_roles: Array[RoleDef] = []) -> void:
	reset()
	script_roles = p_script_roles if not p_script_roles.is_empty() else RoleDef.load_all()

	for i in roles.size():
		add_player(PlayerState.new(StringName("p%d" % i), "P%d" % i, i, roles[i]))


## Starts the game the Storyteller put together, with the real players. Check
## [method GameSetup.can_start] first, then set [member storyteller] and call [method next_phase].
func start_from(game_setup: GameSetup) -> void:
	reset()
	_seat_players(game_setup)


## Back to the start of the same game, for [History] to play it again. The timer keeps running.
func start_again_from(game_setup: GameSetup) -> void:
	_clear()
	_seat_players(game_setup)


func _seat_players(game_setup: GameSetup) -> void:
	script_roles = RoleDef.load_all()

	for i in game_setup.seats.size():
		var seat := game_setup.seats[i]
		add_player(PlayerState.new(seat.player_id, seat.display_name, i, seat.role))


## Lets each role make its choices before the first night, such as the red herring.
## [method next_phase] calls it when setup ends. Nothing is asked about someone who left by then.
func prepare() -> void:
	for p in players:
		if not p.departed:
			p.ability.prepare()


func add_player(player: PlayerState) -> void:
	_give_ability(player)
	players.append(player)


## Makes [param player] become [param role] during the game, with a fresh ability, and tells them.
func change_role(player: PlayerState, role: RoleDef) -> void:
	# The old ability must stop reacting before it's replaced
	player.ability.stop_listening()

	player.role = role
	player.shown_role = role
	_give_ability(player)

	# Always the truth, even if they're poisoned, so there's no form for the Storyteller to fill in
	_send(IdentityInfo.new(player, RoleReveal.new(role.id), player))


## Each player gets their own copy, so two players never share an ability's state.
func _give_ability(player: PlayerState) -> void:
	player.ability = player.role.ability.duplicate()
	player.ability.me = player
	player.ability.connect_signals()


func player_by_id(p_id: StringName) -> PlayerState:
	for p in players:
		if p.id == p_id:
			return p
	return null


## Whether [param player]'s ability works right now: not departed, not poisoned,
## and alive (unless the ability works when dead).
func is_working(player: PlayerState) -> bool:
	if player.departed or player.has_status(Statuses.POISONED):
		return false
	return player.alive or player.ability.works_when_dead()


## Whether [param player] wakes and uses their ability tonight. A poisoned info ability
## still acts ([method tell] may make what it learns false); any other poisoned ability doesn't.
## Not the same as [method is_working], which says whether an ability affects queries.
func can_act(player: PlayerState) -> bool:
	if player.departed or not player.ability.wakes():
		return false
	if player.has_status(Statuses.POISONED):
		return player.ability.gives_info()
	return true


## The script's [RoleDef] for [param role_id], or null if it isn't on the script.
func script_role(role_id: StringName) -> RoleDef:
	for r in script_roles:
		if r.id == role_id:
			return r
	return null


## Lets every working ability change the answer to [param query], then returns it.
## For example, a Spy changes how they register, or a Soldier prevents an attack.
func ask(query: Query) -> Query:
	for p in players:
		if is_working(p):
			p.ability.modify(query)
	return query


## Kills [param target], unless something saves them from a Demon's attack.
## [param cause] is a [DeathCauses] id.
func kill(target: PlayerState, attacker: PlayerState, cause: StringName) -> void:
	# The kill fails if the target is already dead or has left
	if not target.is_in_play():
		return

	# A Demon's kill fails if the target is protected or the attack is prevented
	if cause == DeathCauses.DEMON:
		if target.has_status(Statuses.PROTECTED):
			EventBus.attack_blocked.emit(target.id)
			return

		var attack := ask(AttackQuery.new(target, attacker)) as AttackQuery
		if attack.prevented:
			EventBus.attack_blocked.emit(target.id)
			return
		if attack.redirected_to != null:
			self.kill(attack.redirected_to, attacker, cause)
			return

	# Kill the target, let everyone know, then see if the game is over
	target.alive = false
	if Phases.is_night(phase):
		night.deaths.append(target)
	EventBus.player_died.emit(target.id, cause)
	check_win(DeathContext.new(target, cause))


## Executes [param player]. It's announced even if they were already dead, since it still counts as
## the day's execution.
func execute(player: PlayerState) -> void:
	if player.departed:
		return

	# Set before anyone hears of it, so [method Day.nominate] sees the Virgin's execution
	day.executed = player
	EventBus.player_executed.emit(player.id)
	self.kill(player, null, DeathCauses.EXECUTION)


## [param player] leaves the game for good, such as by disconnecting. It isn't a death, so abilities
## that react to deaths don't notice (RULE-40).
func depart(player: PlayerState) -> void:
	# People leaving after the game don't change how it ended
	if player.departed or self.winner != Winners.NONE:
		return

	# The Scarlet Woman may take over here, before the win check
	player.departed = true
	EventBus.player_departed.emit(player.id)

	# Ends what their ability was still doing, such as the Poisoner's poison
	player.ability.stop_listening()

	# Nobody can choose for them anymore, so the night goes on with the next one
	if night.current == player:
		night.current = null
	check_win()


func can_claim_day_ability(player: PlayerState, target: PlayerState) -> bool:
	return Phases.is_day(phase) and player.is_in_play() and not target.departed


## [param player] publicly claims to use a day ability on [param target], such as the Slayer's
## shot. Anyone may claim it, so everyone hears about it whether or not it's a bluff.
func claim_day_ability(player: PlayerState, target: PlayerState) -> void:
	if not can_claim_day_ability(player, target):
		return

	# Announce it before anything happens, so a failed shot looks the same as a bluff
	EventBus.day_ability_claimed.emit(player.id, target.id)

	# Other roles are bluffing. Their own ability, such as the Monk's, must not be used
	if player.ability.acts_by_day():
		player.ability.act([target] as Array[PlayerState])


## Puts a [Statuses] id on [param player].
func add_status(player: PlayerState, status: StringName) -> void:
	player.statuses[status] = true


func remove_status(player: PlayerState, status: StringName) -> void:
	if player.has_status(status):
		player.statuses[status] = false


## Tells a player what [param form] says, once the Storyteller has filled it in or confirmed it.
func tell(form: InfoForm) -> void:
	# A new form starts on a valid answer, so if it has none there is nothing to tell
	if not form.is_valid():
		return

	if answers != null:
		if form.needs_confirming():
			answers.give_to(InfoQuestion.new(form))
	elif form.needs_storyteller():
		form_filler.call(form)

	# The Storyteller may have picked something that isn't allowed
	if not form.is_valid():
		push_error("Invalid form answer, using the default")
		form.pick_default()

	_send(form.to_info())


func announce(kind: StringName) -> void:
	EventBus.announced.emit(kind)


## Asks the Storyteller to pick one of [param options]. [param reason] is a [ChoiceReasons] id.
## [param context] tells them who it's about: "about" is whose role causes the question, see also
## [method ApparentRoleQuery.to_view].
func choose(options: Array, reason: StringName, context := {}) -> Variant:
	var choice: Variant
	if answers == null:
		choice = storyteller.call(options, reason)
	elif not options.is_empty():
		var question := ChoiceQuestion.new(options, reason, context)
		# With a single option, there is nothing to ask
		if options.size() > 1:
			answers.give_to(question)
		choice = question.picked

	if choice != null:
		EventBus.storyteller_chose.emit(reason, choice.id)
	return choice


func set_phase(p_phase: StringName) -> void:
	self.phase = p_phase
	EventBus.phase_changed.emit(p_phase)


## Moves the game on, whenever the Storyteller decides to (RULE-13). Closes the vote or the day if
## one is open. Does nothing once the game is over.
func next_phase() -> void:
	match self.phase:
		Phases.SETUP:
			prepare()
			start_night()
		Phases.FIRST_NIGHT, Phases.NIGHT:
			end_night()
		Phases.DAWN:
			set_phase(Phases.TALKS)
		Phases.TALKS:
			set_phase(Phases.DISCUSSION)
		Phases.DISCUSSION:
			set_phase(Phases.NOMINATIONS)
		Phases.VOTING:
			day.close_vote()
		Phases.NOMINATIONS:
			# An execution gets its own phase, or may end the game. Otherwise, go straight to dusk
			day.end()
			if self.phase == Phases.NOMINATIONS:
				set_phase(Phases.DUSK)
		Phases.EXECUTION:
			set_phase(Phases.DUSK)
		Phases.DUSK:
			start_night()


## Clears what lasts until nightfall, such as poison, and starts a new [Night]. On the first one,
## evil learns each other.
func start_night() -> void:
	for p in players:
		for status in Statuses.UNTIL_NIGHT:
			remove_status(p, status)

	night_number += 1
	var is_first := night_number == 1
	night = Night.new(is_first)

	# The new night must be ready before anyone hears of it
	set_phase(Phases.FIRST_NIGHT if is_first else Phases.NIGHT)
	if is_first:
		night.tell_evil()


## Clears what lasts until dawn, the Monk's protection, starts a new [Day], and announces who died
## (RULE-12).
func end_night() -> void:
	for p in players:
		remove_status(p, Statuses.PROTECTED)

	day = Day.new()
	days.append(day)
	set_phase(Phases.DAWN)
	EventBus.night_deaths_announced.emit(PlayerState.ids(night.deaths))


## Ends the game with [param p_winner]. Only the first call counts.
func end_game(p_winner: StringName) -> void:
	if p_winner == Winners.NONE or self.winner != Winners.NONE:
		return

	self.winner = p_winner
	set_phase(Phases.GAME_OVER)
	EventBus.game_over.emit(p_winner)


## The Storyteller ends the game early and picks who won (RULE-41).
func declare_winner(p_winner: StringName) -> void:
	if p_winner == Winners.NONE or self.winner != Winners.NONE:
		return

	EventBus.winner_declared.emit(p_winner)
	end_game(p_winner)


## Shows everyone the role [param player] started with. Only once the game is over.
func reveal_role(player: PlayerState) -> void:
	if self.winner == Winners.NONE or self.revealed.has(player):
		return

	self.revealed.append(player)
	EventBus.role_revealed.emit(player.id, player.starting_role.id)


## Whether the game is over and nothing is secret anymore.
func is_all_revealed() -> bool:
	return self.winner != Winners.NONE and self.revealed.size() == self.players.size()


## Ends the game if a side has won. [param context] says what just happened, such as a
## [DeathContext]. Leave it out when only the general rules apply.
func check_win(context: WinContext = WinContext.new()) -> void:
	end_game(WinCheck.check(players, context))


func _first_option(options: Array, _reason: StringName) -> Variant:
	return options[0] if not options.is_empty() else null


func _keep_default(_form: InfoForm) -> void:
	pass


func _send(info: Info) -> void:
	EventBus.info_told.emit(info)
