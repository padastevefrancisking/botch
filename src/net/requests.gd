class_name Requests
extends RefCounted

## Host side: checks what people ask for, then does it (NET-04). Every [RequestKinds] id has a rule
## that says who may send it and when. Nothing in the data is trusted, not even its types.

## The host removed [param member] from the room.
signal member_removed(member: Member)

## How much time can be added or taken away at once.
const MAX_CHANGE_SECONDS := 600.0


class Rule:
	## Called with the sender, says whether they may ever send this.
	var may_send: Callable
	## When it makes sense. At least one of them.
	var in_lobby: bool
	var in_game: bool
	## Called with the data, returns a [RefuseReasons] id. The first argument is the sender, or for an
	## action, their player.
	var run: Callable
	## Whether it's part of the game, so it goes through [History] and can be undone.
	var is_action := false
	## Whether it's something a player does, which the Storyteller can also do for them (ST-16).
	var is_for_player := false
	## The only data that is kept for a player's action, or empty if it needs none.
	var needs := ""

	func _init(p_may_send: Callable, p_in_lobby: bool, p_in_game: bool, p_run: Callable) -> void:
		self.may_send = p_may_send
		self.in_lobby = p_in_lobby
		self.in_game = p_in_game
		self.run = p_run


## Everything done in the game that is going on.
var history: History

var _room: Room
var _rules: Dictionary[StringName, Rule] = {}


func _init(room: Room) -> void:
	_room = room
	history = History.new(_run_action)

	_in_lobby(RequestKinds.TAKE_SEAT, _is_anyone, _take_seat)
	_in_lobby(RequestKinds.LEAVE_SEAT, _is_anyone, _leave_seat)
	_in_lobby(RequestKinds.SET_LOOK, _is_anyone, _set_look)
	_in_lobby(RequestKinds.GIVE_STORYTELLER, _is_host_or_storyteller, _give_storyteller)

	_in_lobby(RequestKinds.REMOVE_MEMBER, _is_host, _remove_member)

	_in_lobby(RequestKinds.SET_SEAT_COUNT, _is_storyteller, _set_seat_count)
	_in_lobby(RequestKinds.MOVE_SEAT, _is_storyteller, _move_seat)
	_in_lobby(RequestKinds.ASSIGN_ROLE, _is_storyteller, _assign_role)
	_in_lobby(RequestKinds.SHUFFLE_ROLES, _is_storyteller, _shuffle_roles)
	_in_lobby(RequestKinds.RANDOM_ROLES, _is_storyteller, _random_roles)
	_in_lobby(RequestKinds.START_GAME, _is_storyteller, _start_game)

	_any_time(RequestKinds.SET_PHASE_SECONDS, _is_storyteller, _set_phase_seconds)

	_player_action(RequestKinds.NOMINATE, _nominate, "target")
	_player_action(RequestKinds.RAISE_HAND, _raise_hand, "nominee")
	_player_action(RequestKinds.LOWER_HAND, _lower_hand, "nominee")
	_player_action(RequestKinds.CLAIM, _claim, "target")
	_player_action(RequestKinds.PICK, _pick, "targets")

	_action(RequestKinds.NEXT_PHASE, _is_storyteller, _next_phase)
	_action(RequestKinds.WAKE_NEXT, _is_storyteller, _wake_next)
	_action(RequestKinds.GIVE_INFO, _is_storyteller, _give_info)
	_in_game(RequestKinds.PAUSE_TIMER, _is_storyteller, _pause_timer)
	_in_game(RequestKinds.CHANGE_TIMER, _is_storyteller, _change_timer)
	_in_game(RequestKinds.RESTART_TIMER, _is_storyteller, _restart_timer)
	_action(RequestKinds.DECLARE_WINNER, _is_storyteller, _declare_winner)
	_in_game(RequestKinds.CONFIRM, _is_storyteller, _confirm)
	_in_game(RequestKinds.SEND_BACK, _is_storyteller, _send_back)
	_in_game(RequestKinds.UNDO, _is_storyteller, _undo)
	_in_game(RequestKinds.REVEAL_ROLES, _is_storyteller, _reveal_roles)
	_in_game(RequestKinds.MARK_GONE, _is_storyteller, _mark_gone)
	_in_game(RequestKinds.SET_NOTE, _is_storyteller, _set_note)
	_action(RequestKinds.ANNOUNCE, _is_storyteller, _announce)

	_in_game(RequestKinds.BACK_TO_LOBBY, _is_host, _back_to_lobby)


## Does what [param sender] asked for if the rules allow it. Returns a [RefuseReasons] id.
func handle(sender: Member, kind: Variant, data: Variant) -> StringName:
	if not _is_text(kind) or not data is Dictionary:
		return RefuseReasons.BAD_REQUEST

	var rule: Rule = _rules.get(StringName(kind))
	if rule == null:
		return RefuseReasons.BAD_REQUEST
	if not rule.may_send.call(sender):
		return RefuseReasons.NOT_ALLOWED
	if not (rule.in_game if _room.is_playing else rule.in_lobby):
		return RefuseReasons.NOT_NOW

	# Without the Storyteller, all that can happen is that the host ends the game (NET-13)
	if _room.is_waiting() and StringName(kind) != RequestKinds.BACK_TO_LOBBY:
		return RefuseReasons.NOT_NOW
	return _do(rule, sender, StringName(kind), data)


## [param member] leaves the room for good. If they were playing, they are now Departed.
func leave(member: Member) -> void:
	if _room.is_playing and _room.seat_of(member) != null:
		history.add(GameAction.new(GameAction.DEPART, member.id))
	_room.leave(member)


func _in_lobby(kind: StringName, may_send: Callable, run: Callable) -> void:
	_rules[kind] = Rule.new(may_send, true, false, run)


func _in_game(kind: StringName, may_send: Callable, run: Callable) -> void:
	_rules[kind] = Rule.new(may_send, false, true, run)


func _action(kind: StringName, may_send: Callable, run: Callable) -> void:
	_in_game(kind, may_send, run)
	_rules[kind].is_action = true


func _player_action(kind: StringName, run: Callable, needs := "") -> void:
	_action(kind, _is_player_or_storyteller, run)
	_rules[kind].is_for_player = true
	_rules[kind].needs = needs


func _do(rule: Rule, sender: Member, kind: StringName, data: Dictionary) -> StringName:
	if not rule.is_action:
		return rule.run.call(sender, data)

	if not rule.is_for_player:
		return history.add(GameAction.new(kind, &"", data))

	# Only the Storyteller may say who it's for
	var is_storyteller := _is_storyteller(sender)
	var player_id := _id(data, "player") if is_storyteller else sender.id
	if data.has("player") and _id(data, "player") != player_id:
		return RefuseReasons.NOT_ALLOWED
	if GameManager.player_by_id(player_id) == null:
		return RefuseReasons.BAD_REQUEST

	# Nothing else, because people read what is kept, and nobody has checked the rest
	var kept := {rule.needs: data[rule.needs]} if data.has(rule.needs) else {}
	return history.add(GameAction.new(kind, player_id, kept, is_storyteller))


func _run_action(action: GameAction) -> StringName:
	return _rules[action.kind].run.call(GameManager.player_by_id(action.player_id), action.data)


func _any_time(kind: StringName, may_send: Callable, run: Callable) -> void:
	_rules[kind] = Rule.new(may_send, true, true, run)


# Who may send it


func _is_anyone(_sender: Member) -> bool:
	return true


func _is_host(sender: Member) -> bool:
	return sender.id == _room.host_id


func _is_storyteller(sender: Member) -> bool:
	return sender.id == _room.storyteller_id


func _is_host_or_storyteller(sender: Member) -> bool:
	return _is_host(sender) or _is_storyteller(sender)


func _is_player(sender: Member) -> bool:
	return _room.seat_of(sender) != null


func _is_player_or_storyteller(sender: Member) -> bool:
	return _is_player(sender) or _is_storyteller(sender)


# In the lobby


## With "member", the Storyteller gives someone else a seat.
func _take_seat(sender: Member, data: Dictionary) -> StringName:
	var member := _who_moves(sender, data)
	if member == null:
		return RefuseReasons.BAD_REQUEST
	if member != sender and not _is_storyteller(sender):
		return RefuseReasons.NOT_ALLOWED
	if _room.seat_of(member) != null:
		return RefuseReasons.NOT_NOW
	if not _room.can_sit():
		return RefuseReasons.ROOM_FULL

	_room.sit(member)
	return RefuseReasons.NONE


## With "member", the Storyteller lets someone else watch.
func _leave_seat(sender: Member, data: Dictionary) -> StringName:
	var member := _who_moves(sender, data)
	if member == null:
		return RefuseReasons.BAD_REQUEST
	if member != sender and not _is_storyteller(sender):
		return RefuseReasons.NOT_ALLOWED
	if _room.seat_of(member) == null:
		return RefuseReasons.NOT_NOW
	if _room.spectators().size() >= RoomLimits.SPECTATORS:
		return RefuseReasons.ROOM_FULL

	_room.stand_up(member)
	return RefuseReasons.NONE


## Whoever "member" names, or the sender if it isn't there. Null if it names nobody.
func _who_moves(sender: Member, data: Dictionary) -> Member:
	return _room.member_by_id(_id(data, "member")) if data.has("member") else sender


## Needs "count". Nobody loses their seat over it.
func _set_seat_count(_sender: Member, data: Dictionary) -> StringName:
	var count: Variant = data.get("count")
	if not count is int or count < RoomLimits.MIN_PLAYERS or count > RoomLimits.PLAYERS:
		return RefuseReasons.BAD_REQUEST
	if count < _room.game_setup.seats.size():
		return RefuseReasons.NOT_NOW

	_room.seat_count = count
	return RefuseReasons.NONE


## Needs "look", a [Looks] id. Always for themselves.
func _set_look(sender: Member, data: Dictionary) -> StringName:
	var look := _id(data, "look")
	if not Looks.ALL.has(look):
		return RefuseReasons.BAD_REQUEST
	if look != sender.look and not Looks.not_taken(_room.members).has(look):
		return RefuseReasons.LOOK_TAKEN

	sender.look = look
	return RefuseReasons.NONE


## Needs "member", their id.
func _give_storyteller(_sender: Member, data: Dictionary) -> StringName:
	var member := _room.member_by_id(_id(data, "member"))
	if member == null:
		return RefuseReasons.BAD_REQUEST
	if _is_storyteller(member) or not member.is_online:
		return RefuseReasons.NOT_NOW

	_room.give_storyteller(member)
	return RefuseReasons.NONE


## Needs "member", anyone but the host. They can join again, as there are no accounts to keep out.
func _remove_member(sender: Member, data: Dictionary) -> StringName:
	var member := _room.member_by_id(_id(data, "member"))
	if member == null or member == sender:
		return RefuseReasons.BAD_REQUEST

	_room.leave(member)
	member_removed.emit(member)
	return RefuseReasons.NONE


## Needs "member", and "position", where 0 is the first seat.
func _move_seat(_sender: Member, data: Dictionary) -> StringName:
	var seat := _seat(data)
	if seat == null or not data.get("position") is int:
		return RefuseReasons.BAD_REQUEST

	_room.game_setup.move_seat(seat, data["position"])
	return RefuseReasons.NONE


## Needs "member", and "role", where an empty id clears it.
func _assign_role(_sender: Member, data: Dictionary) -> StringName:
	var seat := _seat(data)
	var role_id := _id(data, "role")
	if seat == null or not _is_text(data.get("role")):
		return RefuseReasons.BAD_REQUEST
	if role_id != &"" and not Roles.ALL.has(role_id):
		return RefuseReasons.BAD_REQUEST

	_room.game_setup.assign(seat, RoleDef.load_by_id(role_id) if role_id != &"" else null)
	return RefuseReasons.NONE


func _shuffle_roles(_sender: Member, _data: Dictionary) -> StringName:
	_room.game_setup.shuffle_roles()
	return RefuseReasons.NONE


## Refused while there are too few players for a game.
func _random_roles(_sender: Member, _data: Dictionary) -> StringName:
	if _room.game_setup.seats.size() < RoomLimits.MIN_PLAYERS:
		return RefuseReasons.NOT_NOW

	_room.game_setup.randomize_roles(RoleDef.load_all())
	return RefuseReasons.NONE


func _start_game(_sender: Member, _data: Dictionary) -> StringName:
	if not _room.can_start():
		return RefuseReasons.NOT_NOW

	_room.is_playing = true
	history.start(_room.game_setup, _room.phase_seconds)
	return RefuseReasons.NONE


# In the lobby and in the game


## Needs "phase", one that has a timer, and "seconds". The current phase keeps its time until its
## timer is restarted.
func _set_phase_seconds(_sender: Member, data: Dictionary) -> StringName:
	var phase := _id(data, "phase")
	var seconds: Variant = data.get("seconds")
	if not Phases.DEFAULT_SECONDS.has(phase) or not (seconds is float or seconds is int):
		return RefuseReasons.BAD_REQUEST
	# Written this way round so that NAN is refused too
	if not (seconds >= Phases.MIN_SECONDS and seconds <= Phases.MAX_SECONDS):
		return RefuseReasons.BAD_REQUEST

	_room.phase_seconds[phase] = float(seconds)
	return RefuseReasons.NONE


# In the game: players. From the Storyteller, these also need "player", the id of who it's for


## Needs "target", a player's id.
func _nominate(player: PlayerState, data: Dictionary) -> StringName:
	var target := _target(data)
	if target == null:
		return RefuseReasons.BAD_REQUEST
	if not GameManager.day.can_nominate(player, target):
		return RefuseReasons.NOT_NOW

	GameManager.day.nominate(player, target)
	return RefuseReasons.NONE


## With "nominee", only if the vote is still about them, so a late hand stays out of the next one.
## Refused if it's already up, so that sending it again and again doesn't fill the [History].
func _raise_hand(player: PlayerState, data: Dictionary) -> StringName:
	if not _is_voting(data) or not GameManager.day.can_vote(player):
		return RefuseReasons.NOT_NOW
	if GameManager.day.current.hands.has(player):
		return RefuseReasons.NOT_NOW

	GameManager.day.raise_hand(player)
	return RefuseReasons.NONE


## With "nominee", like [method _raise_hand].
func _lower_hand(player: PlayerState, data: Dictionary) -> StringName:
	if not _is_voting(data) or not GameManager.day.current.hands.has(player):
		return RefuseReasons.NOT_NOW

	GameManager.day.lower_hand(player)
	return RefuseReasons.NONE


## The vote itself stays open when the game ends in the middle of it, in case that is undone.
func _is_voting(data: Dictionary) -> bool:
	var current := GameManager.day.current
	if GameManager.phase != Phases.VOTING or current == null:
		return false
	return not data.has("nominee") or _id(data, "nominee") == current.nominee.id


## Needs "target", a player's id.
func _claim(player: PlayerState, data: Dictionary) -> StringName:
	var target := _target(data)
	if target == null:
		return RefuseReasons.BAD_REQUEST
	if not GameManager.can_claim_day_ability(player, target):
		return RefuseReasons.NOT_NOW

	GameManager.claim_day_ability(player, target)
	return RefuseReasons.NONE


## Needs "targets", a list of player ids.
func _pick(player: PlayerState, data: Dictionary) -> StringName:
	# Before looking at the targets, so someone asleep always gets the same answer
	if GameManager.night.current != player or player.departed:
		return RefuseReasons.NOT_NOW

	var targets := _targets(data)
	if targets.is_empty():
		return RefuseReasons.BAD_REQUEST
	if not GameManager.night.can_pick(targets):
		return RefuseReasons.NOT_NOW

	GameManager.night.act(targets)
	return RefuseReasons.NONE


# In the game: the Storyteller


## Needs "question", its number. Without an "answer", they agree with the default. The [Question]
## says what an answer looks like.
func _confirm(_sender: Member, data: Dictionary) -> StringName:
	var number: Variant = data.get("question")
	if not number is int:
		return RefuseReasons.BAD_REQUEST
	return history.answer(number, data.get("answer"))


## Needs "question", its number. The player can then try again, or the Storyteller does it for them.
func _send_back(_sender: Member, data: Dictionary) -> StringName:
	var number: Variant = data.get("question")
	if not number is int:
		return RefuseReasons.BAD_REQUEST
	return history.send_back(number)


## With "number", only if that is still the step from [method History.next_undo], so it never takes
## back something else.
func _undo(_sender: Member, data: Dictionary) -> StringName:
	if not history.can_undo():
		return RefuseReasons.NOT_NOW
	if data.has("number") and not is_same(data["number"], history.next_undo()["number"]):
		return RefuseReasons.NOT_NOW

	history.undo()
	return RefuseReasons.NONE


## With "phase", only if that is still the current one, so a double click doesn't skip a phase.
func _next_phase(_player: PlayerState, data: Dictionary) -> StringName:
	if GameManager.winner != Winners.NONE:
		return RefuseReasons.NOT_NOW
	if data.has("phase") and _id(data, "phase") != GameManager.phase:
		return RefuseReasons.NOT_NOW

	GameManager.next_phase()
	return RefuseReasons.NONE


## Also skips whoever is awake without acting. With "awake", their id or empty for nobody, only if
## that is still true, so a double click doesn't skip anyone.
func _wake_next(_player: PlayerState, data: Dictionary) -> StringName:
	if not Phases.is_night(GameManager.phase):
		return RefuseReasons.NOT_NOW
	var current := GameManager.night.current
	if data.has("awake") and _id(data, "awake") != (current.id if current != null else &""):
		return RefuseReasons.NOT_NOW

	GameManager.night.wake_next()
	return RefuseReasons.NONE


## Lets the player who is awake learn something. Roles that pick someone do it themselves.
func _give_info(_player: PlayerState, _data: Dictionary) -> StringName:
	if not GameManager.night.can_pick([]):
		return RefuseReasons.NOT_NOW

	GameManager.night.act()
	return RefuseReasons.NONE


## Needs "is_paused".
func _pause_timer(_sender: Member, data: Dictionary) -> StringName:
	if not data.get("is_paused") is bool:
		return RefuseReasons.BAD_REQUEST
	if not GameManager.timer.has_timer():
		return RefuseReasons.NOT_NOW

	GameManager.timer.pause(data["is_paused"])
	return RefuseReasons.NONE


## Needs "seconds", up to [constant MAX_CHANGE_SECONDS]. Below 0, it takes time away.
func _change_timer(_sender: Member, data: Dictionary) -> StringName:
	var seconds: Variant = data.get("seconds")
	if not (seconds is float or seconds is int):
		return RefuseReasons.BAD_REQUEST
	# Written this way round so that NAN is refused too
	if seconds == 0 or not absf(seconds) <= MAX_CHANGE_SECONDS:
		return RefuseReasons.BAD_REQUEST
	if not GameManager.timer.has_timer():
		return RefuseReasons.NOT_NOW
	# Time is already up
	if seconds < 0 and GameManager.timer.is_stopped():
		return RefuseReasons.NOT_NOW

	GameManager.timer.change(seconds)
	return RefuseReasons.NONE


func _restart_timer(_sender: Member, _data: Dictionary) -> StringName:
	if not GameManager.timer.has_timer():
		return RefuseReasons.NOT_NOW

	GameManager.timer.restart(GameManager.phase)
	return RefuseReasons.NONE


## Needs "winner", a [Winners] id.
func _declare_winner(_player: PlayerState, data: Dictionary) -> StringName:
	var winner := _id(data, "winner")
	if winner != Winners.GOOD and winner != Winners.EVIL:
		return RefuseReasons.BAD_REQUEST
	if GameManager.winner != Winners.NONE:
		return RefuseReasons.NOT_NOW

	GameManager.declare_winner(winner)
	return RefuseReasons.NONE


## Needs "player", whose role to show. Without it, everyone's.
func _reveal_roles(_sender: Member, data: Dictionary) -> StringName:
	var chosen: Array[PlayerState] = GameManager.players.duplicate()
	if data.has("player"):
		chosen = [GameManager.player_by_id(_id(data, "player"))]
		if chosen[0] == null:
			return RefuseReasons.BAD_REQUEST

	chosen = chosen.filter(func(p: PlayerState) -> bool: return not GameManager.revealed.has(p))
	if GameManager.winner == Winners.NONE or chosen.is_empty():
		return RefuseReasons.NOT_NOW

	for player in chosen:
		GameManager.reveal_role(player)
	return RefuseReasons.NONE


## Needs "member", someone who plays and whose connection dropped (RULE-40).
func _mark_gone(_sender: Member, data: Dictionary) -> StringName:
	var member := _room.member_by_id(_id(data, "member"))
	if member == null or _room.seat_of(member) == null:
		return RefuseReasons.BAD_REQUEST
	if member.is_online:
		return RefuseReasons.NOT_NOW

	leave(member)
	return RefuseReasons.NONE


## Needs "player" and "text", which replaces what it said before. Kept in the room, because undo
## plays the game again without them.
func _set_note(_sender: Member, data: Dictionary) -> StringName:
	var player := GameManager.player_by_id(_id(data, "player"))
	if player == null or not _is_text(data.get("text")):
		return RefuseReasons.BAD_REQUEST

	var text := String(data["text"]).strip_escapes().strip_edges()
	_room.notes[player.id] = text.left(RoomLimits.NOTE_LENGTH)
	return RefuseReasons.NONE


## Needs "announcement", an [Announcements] id. Undo leaves it alone, as everyone has heard it.
func _announce(_player: PlayerState, data: Dictionary) -> StringName:
	var kind := _id(data, "announcement")
	if not Announcements.ALL.has(kind):
		return RefuseReasons.BAD_REQUEST

	GameManager.announce(kind)
	return RefuseReasons.NONE


# In the game: the host


## Once the game is over, or to end it while the Storyteller is away.
func _back_to_lobby(_sender: Member, _data: Dictionary) -> StringName:
	if GameManager.winner == Winners.NONE and not _room.is_waiting():
		return RefuseReasons.NOT_NOW

	_room.end_game()
	GameManager.reset()
	return RefuseReasons.NONE


# Reading the data


func _is_text(value: Variant) -> bool:
	return value is String or value is StringName


## The id under [param key], or an empty one if there is none.
func _id(data: Dictionary, key: String) -> StringName:
	var value: Variant = data.get(key)
	return StringName(value) if _is_text(value) else &""


func _seat(data: Dictionary) -> Seat:
	var member := _room.member_by_id(_id(data, "member"))
	return _room.seat_of(member) if member != null else null


func _target(data: Dictionary) -> PlayerState:
	return GameManager.player_by_id(_id(data, "target"))


## Everyone in "targets", or an empty list if any of them makes no sense.
func _targets(data: Dictionary) -> Array[PlayerState]:
	var out: Array[PlayerState] = []
	var ids: Variant = data.get("targets")
	if not ids is Array or ids.size() > GameManager.players.size():
		return out

	for id: Variant in ids:
		var player := GameManager.player_by_id(StringName(id)) if _is_text(id) else null
		if player == null:
			return []
		out.append(player)
	return out
