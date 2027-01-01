class_name History
extends RefCounted

## Everything done in this game, in order. To undo a step (ST-13), the game is played again from the
## start without it. That works because the same actions always lead to the same game, so the rules
## must never depend on luck or on the time.
##
## The same trick lets the game wait for the Storyteller (ST-11). An action that raises a question
## is taken back at once, and done again with the answer.

## Once the players have seen one of these, undoing it can't make them forget.
const EYE_CATCHING: Array[StringName] = [
	LogKinds.TOLD,
	LogKinds.VOTED,
	LogKinds.VOTE_CANCELLED,
	LogKinds.CLAIMED,
	LogKinds.EXECUTED,
	LogKinds.NIGHT_DEATHS,
	LogKinds.GAME_OVER,
]

## The entries that say so when the Storyteller did it for a player.
const SAYS_WHO_DID_IT: Array[StringName] = [LogKinds.NOMINATED, LogKinds.CLAIMED, LogKinds.PICKED]

const HANDS: Array[StringName] = [RequestKinds.RAISE_HAND, RequestKinds.LOWER_HAND]

## Does an action that someone asked for. Called with the [GameAction], returns a
## [RefuseReasons] id.
var _run_request: Callable
## The seats and roles the game started with.
var _setup: GameSetup
var _actions: Array[GameAction] = []
## Steps before this position can't be undone anymore.
var _settled := 0
## The action that needs an answer first, or null. It hasn't happened yet.
var _waiting: GameAction
var _question := {}
## Goes up with every question, so an answer can't end up at the next one by accident.
var _question_number := 0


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
	_waiting = null
	GameManager.start_from(_setup)
	GameManager.timer.durations = phase_seconds
	add(GameAction.new(GameAction.START, &""))


## Does [param action] and remembers it, unless it's refused or has to wait for an answer. Returns a
## [RefuseReasons] id.
func add(action: GameAction) -> StringName:
	if _waiting != null and action.is_step() and not _is_asleep(action.player_id):
		# Players may not know that the Storyteller's own step is waiting, see [method waiting]
		var is_secret := action.is_by_player() and not _waiting.is_by_player()
		return RefuseReasons.NOT_NOW if is_secret else RefuseReasons.WAITING

	var reason := _try(action)
	if _waiting != null and action.kind == GameAction.DEPART:
		# The questions may be different now, or the action may not be possible anymore
		var waiting := _waiting
		_waiting = null
		waiting.answers.clear()
		# The Storyteller's own step may not need a yes anymore, but they never gave one. They can
		# press the button again. A player's action always asks again, so it isn't lost
		var is_dropped := _question.has("winner") and not waiting.is_by_player()
		# Nothing is left to ask if that ended the game, not even while it was being prepared
		if GameManager.winner == Winners.NONE and not is_dropped:
			_try(waiting)
	return reason


## The question that has to be answered first, with its "number". Empty if there is none.
func question() -> Dictionary:
	return _question if _waiting != null else {}


## The player's action that is waiting, from [method GameAction.to_view]. Empty if there is none.
## The Storyteller's own steps aren't in here, because players may not know about those.
func waiting() -> Dictionary:
	return _waiting.to_view() if _waiting != null and _waiting.is_by_player() else {}


## Drops the action that question [param number] is about, as if it had never been sent. Returns a
## [RefuseReasons] id.
func send_back(number: int) -> StringName:
	if _waiting == null or number != _question_number or _waiting.kind == GameAction.START:
		return RefuseReasons.NOT_NOW

	_waiting = null
	return RefuseReasons.NONE


## Answers question [param number]. Null agrees with the default. Returns a [RefuseReasons] id.
func answer(number: int, p_answer: Variant) -> StringName:
	if _waiting == null or number != _question_number:
		return RefuseReasons.NOT_NOW

	_waiting.answers.append(p_answer)
	return _try(_waiting)


## Whether this is a player who sleeps right now. They get the same answer whether or not something
## is waiting, so they can't find out that someone else is awake.
func _is_asleep(player_id: StringName) -> bool:
	if player_id == &"" or not Phases.is_night(GameManager.phase):
		return false
	var awake := GameManager.night.current
	return awake == null or awake.id != player_id


func _try(action: GameAction) -> StringName:
	var phase := GameManager.phase
	action.timer_before = GameManager.timer.to_view()
	GameManager.timer.is_held = true
	var answers := Answers.new(action.answers)
	var reason := _run(action, answers)
	if reason == RefuseReasons.NONE and _needs_confirming(action, answers):
		answers.give_to(ConfirmQuestion.new(GameManager.winner))

	# Without every answer, it doesn't count
	var is_open := action.is_step() and not answers.open.is_empty()
	if is_open or answers.has_bad_answer:
		_play_again()
	GameManager.timer.is_held = false

	if answers.has_bad_answer:
		action.answers.pop_back()
		return RefuseReasons.BAD_REQUEST
	if reason != RefuseReasons.NONE:
		return reason
	if is_open:
		_waiting = action
		_question_number += 1
		_question = answers.open
		_question["number"] = _question_number
		_question["action"] = action.to_view()
		return reason

	if action == _waiting:
		_waiting = null
	if GameManager.phase != phase:
		GameManager.timer.restart(GameManager.phase)
	# The first step of a night or day settles everything before it, even if it's undone later.
	# Otherwise the Storyteller could go back through the whole game
	var last := _last_step()
	if action.is_step() and last >= 0 and _actions[last].starts_half_day:
		_settled = _actions.size()

	if action.kind in HANDS:
		_forget_last_hand(action.player_id)
	_actions.append(action)
	return reason


## Only the last thing a player did with their hand matters, so raising and lowering it again and
## again doesn't make the game longer to play again. Stops at the last step, as steps are known by
## their position.
func _forget_last_hand(player_id: StringName) -> void:
	for i in range(_actions.size() - 1, _last_step(), -1):
		if _actions[i].kind in HANDS and _actions[i].player_id == player_id:
			_actions.remove_at(i)


## Called with the game as it would be after [param action].
func _needs_confirming(action: GameAction, answers: Answers) -> bool:
	# Leaving can't be stopped, and when they declare the winner they already know who wins
	if not action.is_step() or action.kind == RequestKinds.DECLARE_WINNER:
		return false
	if GameManager.winner != Winners.NONE:
		return true

	# If there was a question about it, answering that was enough
	return action.is_by_player() and not answers.was_asked


## What [method undo] would take back: "kind", "player", "entries", "was_seen" if players already
## know the result, and a "number" that no other step has. Empty if there is nothing to undo.
func next_undo() -> Dictionary:
	if not can_undo():
		return {}
	if _waiting != null:
		return {
			# Below 0, so it's never the position of a step
			"number": -_question_number,
			"kind": _waiting.kind,
			"player": _waiting.player_id,
			"entries": [],
			"was_seen": false,
		}

	var position := _last_step()
	var step := _actions[position]
	return {
		"number": position,
		"kind": GameAction.WHOLE_START if _starts_over(position) else step.kind,
		"player": step.player_id,
		"entries": step.entries,
		"was_seen": step.entries.any(func(e: Dictionary) -> bool: return e["kind"] in EYE_CATCHING),
	}


func can_undo() -> bool:
	# Before the first answer, the start of the game has nothing to go back to
	var last := _last_step()
	var step := _waiting if _waiting != null else (_actions[last] if last >= 0 else null)
	if step == null or (step.kind == GameAction.START and step.answers.is_empty()):
		return false

	# Nobody can forget a role they've seen, so that settles the whole game
	return _waiting != null or (GameManager.revealed.is_empty() and last >= _settled)


## Takes back the last step, or the last answer if one is waiting. Check [method can_undo] first.
## Hands raised for a vote that is gone now are forgotten with it. Returns a [RefuseReasons] id.
func undo() -> StringName:
	if _waiting != null:
		_reopen(_waiting)
		return RefuseReasons.NONE

	var position := _last_step()
	var step := _actions[position]
	var phase := GameManager.phase
	var starts_over := _starts_over(position)
	var before := _actions.duplicate()

	_actions.remove_at(position)
	# They would go up in an earlier vote if closing that one is undone too
	if step.kind == RequestKinds.NOMINATE:
		_actions.assign(_actions.slice(0, position) + _without_hands(_actions.slice(position)))
	_play_again()

	# Leaving can't be undone, so the game would stay over. Either it already was, or without that
	# step, someone who left since was the Demon
	if _ended_by_leaving():
		_actions = before
		_play_again()
		return RefuseReasons.SOMEONE_LEFT

	# The clock kept running, so it only goes back along with the phase
	if GameManager.phase != phase:
		GameManager.timer.restore(step.timer_before)

	# At night, an announcement would tell everyone that something had happened
	var is_quiet := Phases.is_night(phase) and Phases.is_night(GameManager.phase)
	var note := {"kind": step.kind, "entries": step.entries, "is_public": not is_quiet}
	add(GameAction.new(GameAction.NOTE_UNDONE, step.player_id, note))

	# There is no game without a start, so only its answers are taken back
	if starts_over:
		step.answers.clear()
		_try(step)
	elif step.kind == GameAction.START:
		_reopen(step)
	return RefuseReasons.NONE


func _ended_by_leaving() -> bool:
	return _actions.any(
		func(a: GameAction) -> bool:
			return (
				a.kind == GameAction.DEPART
				and a.entries.any(
					func(e: Dictionary) -> bool: return e["kind"] == LogKinds.GAME_OVER
				)
			)
	)


## Whether undoing the step at [param position] takes back every choice from before the first night.
## If someone left since, the questions may be different, so the old answers could end up at the
## wrong ones.
func _starts_over(position: int) -> bool:
	return (
		_actions[position].kind == GameAction.START
		and _actions.slice(position).any(
			func(a: GameAction) -> bool: return a.kind == GameAction.DEPART
		)
	)


func _without_hands(actions: Array[GameAction]) -> Array[GameAction]:
	return actions.filter(func(a: GameAction) -> bool: return a.kind not in HANDS)


## Asks the last answered question of [param action] again. Without any, the action is dropped.
func _reopen(action: GameAction) -> void:
	_waiting = null
	if not action.answers.is_empty():
		action.answers.pop_back()
		_try(action)


## Puts the game back to its start and does everything again.
func _play_again() -> void:
	var was_held := GameManager.timer.is_held
	GameManager.timer.is_held = true
	GameManager.start_again_from(_setup)
	for action in _actions:
		_run(action, Answers.new(action.answers))
	GameManager.timer.is_held = was_held


func _run(action: GameAction, answers: Answers) -> StringName:
	var phase := GameManager.phase
	var log_size := GameManager.game_log.entries.size()
	var reason := RefuseReasons.NONE

	GameManager.answers = answers
	match action.kind:
		GameAction.START:
			GameManager.next_phase()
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

	GameManager.answers = null

	for entry in GameManager.game_log.entries.slice(log_size):
		if action.is_by_storyteller and entry.kind in SAYS_WHO_DID_IT:
			entry.data["is_by_storyteller"] = true

	action.entries.assign(
		GameManager.game_log.entries.slice(log_size).map(
			func(e: LogEntry) -> Dictionary: return e.to_view()
		)
	)
	# The Storyteller's choices at the start belong to the first night
	action.starts_half_day = (
		action.kind != GameAction.START
		and GameManager.phase != phase
		and (Phases.is_night(GameManager.phase) or GameManager.phase == Phases.DAWN)
	)
	return reason


## The position of the last action that can be undone, or -1.
func _last_step() -> int:
	for i in range(_actions.size() - 1, -1, -1):
		if _actions[i].is_step():
			return i
	return -1
