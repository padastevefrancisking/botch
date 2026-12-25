class_name History
extends RefCounted

## Everything done in this game, in order. To undo a step (ST-13), the game is played again from the
## start without it. That works because the same actions always lead to the same game, so the rules
## must never depend on luck or on the time.

## Once the players have seen one of these, undoing it can't make them forget.
const EYE_CATCHING: Array[StringName] = [
	LogKinds.TOLD,
	LogKinds.CLAIMED,
	LogKinds.EXECUTED,
	LogKinds.NIGHT_DEATHS,
	LogKinds.GAME_OVER,
]

## Does an action that someone asked for. Called with the [GameAction], returns a
## [RefuseReasons] id.
var _run_request: Callable
## The seats and roles the game started with.
var _setup: GameSetup
var _actions: Array[GameAction] = []
## Steps before this position can't be undone anymore.
var _settled := 0


func _init(run_request: Callable) -> void:
	_run_request = run_request


## Starts a new game. The timer follows [param phase_seconds], even when it changes later.
func start(game_setup: GameSetup, phase_seconds: Dictionary[StringName, float]) -> void:
	# A copy, because whoever leaves the room also loses their seat there
	_setup = GameSetup.new()
	for seat in game_setup.seats:
		var copy := Seat.new(seat.player_id, seat.display_name)
		copy.role = seat.role
		_setup.add_seat(copy)

	_actions.clear()
	_settled = 0
	GameManager.start_from(_setup)
	GameManager.timer.durations = phase_seconds
	GameManager.next_phase()


## Does [param action] and remembers it, unless it's refused. Returns a [RefuseReasons] id.
func add(action: GameAction) -> StringName:
	action.timer_before = GameManager.timer.to_view()
	var reason := _run(action)
	if reason != RefuseReasons.NONE:
		return reason

	# The first step of a night or day settles everything before it, even if it's undone later.
	# Otherwise the Storyteller could go back through the whole game
	var last := _last_step()
	if action.is_step() and last >= 0 and _actions[last].starts_half_day:
		_settled = _actions.size()

	_actions.append(action)
	return reason


## What [method undo] would take back: "kind", "player", "entries", and "was_seen" if players
## already know the result. Empty if there is nothing to undo.
func next_undo() -> Dictionary:
	if not can_undo():
		return {}

	var step := _actions[_last_step()]
	return {
		"kind": step.kind,
		"player": step.player_id,
		"entries": step.entries,
		"was_seen": step.entries.any(func(e: Dictionary) -> bool: return e["kind"] in EYE_CATCHING),
	}


func can_undo() -> bool:
	# At the end, everyone sees the roles
	return GameManager.winner == Winners.NONE and _last_step() >= _settled


## Takes back the last step. Check [method can_undo] first. Hands raised for a vote that is gone now
## no longer do anything.
func undo() -> void:
	var position := _last_step()
	var step := _actions[position]
	var phase := GameManager.phase

	_actions.remove_at(position)
	_play_again()

	# The clock kept running, so it only goes back along with the phase
	if GameManager.phase != phase:
		GameManager.timer.restore(step.timer_before)

	# At night, an announcement would tell everyone that something had happened
	var is_quiet := Phases.is_night(phase) and Phases.is_night(GameManager.phase)
	var note := {"kind": step.kind, "entries": step.entries, "is_public": not is_quiet}
	add(GameAction.new(GameAction.NOTE_UNDONE, step.player_id, note))


## Puts the game back to its start and does everything again.
func _play_again() -> void:
	GameManager.timer.is_held = true
	GameManager.start_again_from(_setup)
	GameManager.next_phase()
	for action in _actions:
		_run(action)
	GameManager.timer.is_held = false


func _run(action: GameAction) -> StringName:
	var phase := GameManager.phase
	var log_size := GameManager.game_log.entries.size()
	var reason := RefuseReasons.NONE

	match action.kind:
		GameAction.DEPART:
			GameManager.depart(GameManager.player_by_id(action.player_id))
		GameAction.NOTE_UNDONE:
			EventBus.step_undone.emit(
				action.data["kind"],
				action.player_id,
				action.data["entries"],
				action.data["is_public"]
			)
		_:
			reason = _run_request.call(action)

	action.entries.assign(
		GameManager.game_log.entries.slice(log_size).map(
			func(e: LogEntry) -> Dictionary: return e.to_view()
		)
	)
	action.starts_half_day = (
		GameManager.phase != phase
		and (Phases.is_night(GameManager.phase) or GameManager.phase == Phases.DAWN)
	)
	return reason


## The position of the last action that can be undone, or -1.
func _last_step() -> int:
	for i in range(_actions.size() - 1, -1, -1):
		if _actions[i].is_step():
			return i
	return -1
