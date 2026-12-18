# gdlint:disable=max-public-methods
extends Node

var players: Array[PlayerState] = []
var phase: StringName = Phases.SETUP
var night_number := 0
var day_number := 0
var winner: StringName = Winners.NONE

var storyteller: Callable
var form_filler: Callable

var script_roles: Array[RoleDef] = []


func _init() -> void:
	reset()


func reset() -> void:
	for p in players:
		p.ability.stop_listening()
	players.clear()
	phase = Phases.SETUP
	night_number = 0
	day_number = 0
	winner = Winners.NONE
	storyteller = _first_option
	form_filler = _keep_default
	script_roles.clear()


func setup(roles: Array[RoleDef], p_script_roles: Array[RoleDef] = []) -> void:
	reset()
	script_roles = RoleDef.load_all() if p_script_roles.is_empty() else p_script_roles
	for i in roles.size():
		add_player(PlayerState.new(StringName("p%d" % i), "P%d" % i, i, roles[i], i + 2))


func add_player(player: PlayerState) -> void:
	player.ability = player.role.ability.duplicate()
	player.ability.me = player
	player.ability.connect_signals()
	players.append(player)


func player_by_peer(peer_id: int) -> PlayerState:
	for p in players:
		if p.peer_id == peer_id:
			return p
	return null


## Whether [param player]'s ability works right now: not departed, not hexed,
## and alive (unless the ability works when dead).
func is_working(player: PlayerState) -> bool:
	if player.departed or player.has_status(Statuses.POISONED):
		return false
	return player.alive or player.ability.works_when_dead()


## Whether [param player] wakes and uses their ability tonight. A hexed info ability
## still acts ([method tell] may make what it learns false); any other hexed ability doesn't.
## Not the same as [method is_working], which says whether an ability affects queries.
func can_act(player: PlayerState) -> bool:
	if player.departed:
		return false
	if not (player.alive or player.ability.works_when_dead()):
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


func ask(query: Query) -> Query:
	for p in players:
		if is_working(p):
			p.ability.modify(query)
	return query


func kill(target: PlayerState, attacker: PlayerState, cause: StringName) -> void:
	# Fails the kill when target is not in play
	if not target.is_in_play():
		return

	# A Demon's kill fails if the target is protected or the attack is prevented
	if cause == DeathCauses.DEMON:
		if target.has_status(Statuses.PROTECTED):
			return
		var attack := ask(AttackQuery.new(target, attacker)) as AttackQuery
		if attack.prevented:
			return
		# TODO: Include the test-case where the Demon kills themself

	# Kill the target and emit the event in the event bus
	target.alive = false
	EventBus.player_died.emit(target.id, cause)
	check_win()


func execute(_player: PlayerState) -> void:
	pass


func add_status(player: PlayerState, status: StringName) -> void:
	player.statuses[status] = true


## Gives [param info] to its receiver. Pass the true info (from [code]measure()[/code]).
## If the receiver is hexed, the Storyteller may swap it for one of its false versions.
func tell(info: Info) -> void:
	# If the receiver is poisoned, the Storyteller picks between the truth and false versions
	if info.receiver.has_status(Statuses.POISONED):
		var options: Array[Info] = [info]
		options.append_array(info.false_versions())
		info = choose(options, ChoiceReasons.IMPAIRED_INFO)

	_send(info)


func tell_form(form: InfoForm) -> void:
	if form.needs_storyteller():
		form_filler.call(form)
	if not form.is_valid():
		push_error("Invalid form answer, using the default")
		form.pick_default()
	_send(form.to_info())


func announce(kind: StringName) -> void:
	EventBus.announced.emit(kind)


## Asks the Storyteller to pick one of [param options].
func choose(options: Array, reason: StringName) -> Variant:
	return storyteller.call(options, reason)


func count_votes(_voters: Array[PlayerState]) -> int:
	return 0


func set_phase(p_phase: StringName) -> void:
	self.phase = p_phase
	EventBus.phase_changed.emit(p_phase)


func start_night() -> void:
	night_number += 1


func end_night() -> void:
	day_number += 1


## Wakes players in night order. Gate each one with [method can_act], not [method is_working].
func run_night(_choices: Dictionary) -> void:
	pass


func check_win() -> void:
	pass


func _first_option(options: Array, _reason: StringName) -> Variant:
	return options[0] if not options.is_empty() else null


func _keep_default(_form: InfoForm) -> void:
	pass


func _send(info: Info) -> void:
	EventBus.info_told.emit(info)
