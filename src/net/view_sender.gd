class_name ViewSender
extends RefCounted

## Host side: works out what each person may know (NET-07), and which part of it is new to them.
## Everything a client learns about the game comes from here, so this is where secrets are kept.


## What one person has been sent so far.
class Sent:
	var room := {}
	var was_log_sent := false
	var state := {}
	var entries: Array[LogEntry] = []
	var timer_version := 0


## Long logs are sent in parts, to stay well within what one message may hold.
const LOG_PART := 30

var _room: Room
var _history: History
var _sent: Dictionary[StringName, Sent] = {}
## Goes up whenever the timer is changed, but not as it counts down.
var _timer_version := 1


func _init(room: Room, history: History) -> void:
	_room = room
	_history = history
	GameManager.timer.changed.connect(_on_timer_changed)


## The messages that bring [param member] up to date, for [method GameView.apply]. Empty if nothing
## they may know has changed, so that someone asleep can't tell that anything happened.
func news_for(member: Member) -> Array[Dictionary]:
	var sent := _sent_to(member)
	var out: Array[Dictionary] = []

	var state := state_for(member)
	if state != sent.state:
		out.append({"state": state})
		sent.state = state

	if _room.is_playing and sent.timer_version != _timer_version:
		out.append({"timer": GameManager.timer.to_view()})
		sent.timer_version = _timer_version

	out.append_array(_log_news(sent, log_for(member)))
	return out


## The room for [method Room.load_view], or empty if [param member] already has it like this.
## Sending it anyway would tell someone asleep that something happened.
func room_news_for(member: Member) -> Dictionary:
	# A copy, or it would change along with the room and always look the same
	var view := _room.to_view().duplicate(true)
	var sent := _sent_to(member)
	if view == sent.room:
		return {}
	sent.room = view
	return view


## Forgets what [param member] was sent, so they get everything again.
func forget(member: Member) -> void:
	_sent.erase(member.id)


## Everything [param member] may know right now, apart from the log and the timer.
func state_for(member: Member) -> Dictionary:
	if not _room.is_playing:
		return _setup_for(member)

	var state := {
		"phase": GameManager.phase,
		"night": GameManager.night_number,
		"winner": GameManager.winner,
		"players": GameManager.players.map(_player_view.bind(_sees_everything(member))),
		"on_block": _on_block(),
		"vote": _vote(),
		"waiting": _waiting_for(member),
	}
	if Phases.is_day(GameManager.phase):
		state["day"] = GameManager.day.to_view()
	if _sees_everything(member):
		state["grimoire"] = GameManager.players.map(_page.bind(_is_storyteller(member)))

	if _is_storyteller(member):
		state["undo"] = _history.next_undo()
		state["question"] = _history.question()
		if Phases.is_night(GameManager.phase):
			state["to_wake"] = PlayerState.ids(GameManager.night.still_to_wake())

	var player := GameManager.player_by_id(member.id) if _is_playing(member) else null
	# Until the first night, the Drunk's card would still say that they're the Drunk. The game can
	# also end before that
	if player != null and GameManager.night_number > 0:
		state["role"] = player.shown_role.id

	# Only for whoever is awake and the Storyteller. The others don't learn that someone is
	var awake := _awake()
	if awake != null and (awake == player or _is_storyteller(member)):
		state["awake"] = _awake_view(awake)
	return state


## The log entries [param member] may read: the public ones, and what was private to them.
func log_for(member: Member) -> Array[LogEntry]:
	if not _room.is_playing:
		return []
	if _sees_everything(member):
		return GameManager.game_log.entries.duplicate()
	return GameManager.game_log.entries.filter(
		func(e: LogEntry) -> bool: return e.is_public or _is_about(e, member)
	)


func _is_storyteller(member: Member) -> bool:
	return member.id == _room.storyteller_id


## Whoever was marked as gone and came back only watches, although their player is still in the game
## under the same id (NET-11).
func _is_playing(member: Member) -> bool:
	return _room.seat_of(member) != null


## The Storyteller always does, and everyone else once every role is revealed (ST-10).
func _sees_everything(member: Member) -> bool:
	return _is_storyteller(member) or GameManager.is_all_revealed()


## Before the game, only the Storyteller has anything to see: the roles given out so far.
func _setup_for(member: Member) -> Dictionary:
	if not _is_storyteller(member):
		return {}

	var roles := {}
	for seat in _room.game_setup.seats:
		if seat.role != null:
			roles[seat.player_id] = seat.role.id
	return {"setup_roles": roles}


## A page of the Grimoire. The notes on it are only for the Storyteller, even after the game.
func _page(player: PlayerState, has_note: bool) -> Dictionary:
	var page := GrimoireEntry.new(player).to_view()
	if has_note:
		page["note"] = _room.notes.get(player.id, "")
	return page


func _player_view(player: PlayerState, sees_everything: bool) -> Dictionary:
	return {
		"id": player.id,
		"name": player.display_name,
		"alive": player.alive if sees_everything else _looks_alive(player),
		"departed": player.departed,
		"has_ghost_vote": player.has_ghost_vote,
		"role": player.starting_role.id if GameManager.revealed.has(player) else &"",
	}


## Night deaths are announced at dawn. Until then they still look alive, even to themselves.
func _looks_alive(player: PlayerState) -> bool:
	var is_night := Phases.is_night(GameManager.phase)
	return player.alive or (is_night and GameManager.night.deaths.has(player))


func _on_block() -> StringName:
	if not Phases.is_day(GameManager.phase) or not GameManager.day.has_execution():
		return &""
	return GameManager.day.on_block.id


## The vote going on, or empty. Hands are public, like at a real table. The hand of someone who left
## the game doesn't count anymore (RULE-40).
func _vote() -> Dictionary:
	var current := GameManager.day.current
	if GameManager.phase != Phases.VOTING or current == null:
		return {}
	var hands := current.hands.filter(func(p: PlayerState) -> bool: return not p.departed)
	return {
		"nominee": current.nominee.id,
		"nominator": current.nominator.id,
		"hands": PlayerState.ids(hands),
	}


## The player's action that waits for the Storyteller. Others may only see it by day (ST-12).
func _waiting_for(member: Member) -> Dictionary:
	var waiting := _history.waiting()
	if waiting.is_empty() or Phases.is_day(GameManager.phase):
		return waiting
	var is_theirs: bool = waiting["player"] == member.id and _is_playing(member)
	return waiting if is_theirs or _is_storyteller(member) else {}


func _awake() -> PlayerState:
	return GameManager.night.current if Phases.is_night(GameManager.phase) else null


func _awake_view(player: PlayerState) -> Dictionary:
	# The living first. Whoever died tonight is still among them, or the list would give it away
	var allowed := GameManager.players.filter(player.ability.can_target)
	var living := allowed.filter(_looks_alive)
	living.append_array(allowed.filter(func(p: PlayerState) -> bool: return not _looks_alive(p)))
	var count := player.ability.target_count()
	return {
		"player": player.id,
		"pick_count": count,
		"targets": PlayerState.ids(living) if count > 0 else ([] as Array[StringName]),
	}


## Whether a secret entry is something [param member] was told, or did themselves.
func _is_about(entry: LogEntry, member: Member) -> bool:
	if not _is_playing(member):
		return false
	match entry.kind:
		LogKinds.TOLD:
			return entry.data["info"]["receiver"] == member.id
		LogKinds.PICKED:
			return entry.data["player"] == member.id
	return false


func _sent_to(member: Member) -> Sent:
	if not _sent.has(member.id):
		_sent[member.id] = Sent.new()
	return _sent[member.id]


## The entries that are new since [param sent], in parts. Goes back to the first one that is
## different, as when a step is undone, or when the secret ones appear in between at the end.
func _log_news(sent: Sent, entries: Array[LogEntry]) -> Array[Dictionary]:
	var start := 0
	while start < mini(entries.size(), sent.entries.size()):
		if not entries[start].equals(sent.entries[start]):
			break
		start += 1

	var is_same_log := start == entries.size() and start == sent.entries.size()
	if is_same_log and (sent.was_log_sent or not _room.is_playing):
		return []

	sent.was_log_sent = true
	sent.entries = entries
	var out: Array[Dictionary] = []
	while out.is_empty() or start < entries.size():
		var part := entries.slice(start, start + LOG_PART)
		var views := part.map(func(e: LogEntry) -> Dictionary: return e.to_view())
		out.append({"log_start": start, "log": views, "log_size": entries.size()})
		start += LOG_PART
	return out


func _on_timer_changed() -> void:
	_timer_version += 1
