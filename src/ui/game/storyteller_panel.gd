class_name StorytellerPanel
extends VBoxContainer

## Takes the Storyteller through the game: one button that names the next step, and the question to
## answer first if there is one (ST-06, ST-11).

## Asks the host for something. See [RequestKinds].
signal wanted(kind: StringName, data: Dictionary)
## The same, but only after "Are you sure?".
signal wanted_if_sure(question: String, yes: String, kind: StringName, data: Dictionary)
## The same, to let [param player] sleep without choosing. Call [method skip] if they are sure.
signal skip_wanted(player: StringName)

## How many roles that wake later are named. More would be a wall of text.
const SHOWN_ROLES := 3

@export var prompt: Label
## Who wakes later.
@export var order: Label
@export var next_button: Button
@export var skip_button: Button
@export var question: QuestionPanel
## What we can do for or about the player we clicked.
@export var person: Control
@export var person_label: Label
@export var note: NoteEdit
@export var actions: DayActions
@export var gone_button: Button
@export var reveal_button: Button

var _table: PlayerTable
var _view: GameView
var _room: Room
var _is_choosing := false
## Who we can click for, or empty.
var _choosing_for: StringName
## We just asked to wake someone, so what they learn can be asked as soon as they are awake.
var _is_waking := false
## Who was awake then, if anyone.
var _slept_after: StringName
## Who we clicked, or empty. Only while the circle isn't needed for something else.
var _person: StringName
## Who we can click for that.
var _people := []


func setup(table: PlayerTable) -> void:
	_table = table
	question.setup(table)
	actions.setup(table)
	table.selection_changed.connect(_on_selected)
	next_button.pressed.connect(_on_next)
	skip_button.pressed.connect(_on_skip)
	question.answered.connect(_on_answered)
	question.sent_back.connect(_on_sent_back)
	actions.started.connect(_on_started)
	actions.stopped.connect(_on_stopped)
	actions.wanted.connect(wanted.emit)
	actions.wanted_if_sure.connect(wanted_if_sure.emit)
	note.written.connect(_on_written)
	gone_button.pressed.connect(_on_gone)
	reveal_button.pressed.connect(
		func() -> void: wanted.emit(RequestKinds.REVEAL_ROLES, {"player": _person})
	)


func update(view: GameView, room: Room) -> void:
	_view = view
	_room = room
	question.update(view)
	var is_asking := not view.question().is_empty()
	_choose_for(view.awake() if not is_asking else {})
	_update_people(not is_asking and not _is_choosing)

	prompt.text = "" if is_asking else _prompt()
	prompt.visible = prompt.text != ""
	order.text = "" if is_asking else _order()
	order.visible = order.text != ""
	_refresh_button()

	# Nobody has to choose anything first. Not after an undo, or that would do it again
	var awake := view.awake()
	if _is_waking and awake.get("player", &"") != _slept_after:
		_is_waking = false
		# Whoever we skipped may have been the last one
		if awake.get("pick_count", -1) == 0 and not is_asking:
			wanted.emit(RequestKinds.GIVE_INFO, {})


func _prompt() -> String:
	var awake := _view.awake()
	if awake.is_empty():
		return DayWording.of(_view)
	var who := _with_role(awake["player"])
	if awake["pick_count"] == 0:
		return "%s is awake." % who
	return "%s is choosing. You can also click for them." % who


## The next few roles. The button already names the first one, unless someone is awake.
func _order() -> String:
	var waking := _view.to_wake().slice(0 if not _view.awake().is_empty() else 1)
	order.tooltip_text = "\n".join(waking.map(_with_role))
	var roles: Array = waking.slice(0, SHOWN_ROLES).map(_believed_role)
	if roles.is_empty():
		return "" if _people.is_empty() or _person != &"" else "Click a player for more."
	if waking.size() > SHOWN_ROLES:
		roles.append("%d more" % (waking.size() - SHOWN_ROLES))
	return "After that: %s" % Wording.join(roles)


func _believed_role(id: StringName) -> String:
	for page: Dictionary in _view.grimoire():
		if page["player"] == id:
			return Wording.role_name(page["believed_id"])
	return ""


## The role that wakes them is the one they think they have.
func _with_role(id: StringName) -> String:
	return Wording.with_role(id, _view, "believed_id")


## Lets us click for whoever has to pick, in case they can't (ST-16).
func _choose_for(awake: Dictionary) -> void:
	var is_needed: bool = awake.get("pick_count", 0) > 0
	var who: StringName = awake["player"] if is_needed else &""
	# After a skip, the next one may have to choose right away
	if is_needed and who != _choosing_for:
		_table.choose(awake["pick_count"], awake["targets"])
	elif is_needed:
		_table.allow(awake["targets"])
	elif _is_choosing and _view.question().is_empty():
		_table.stop_choosing()
	_is_choosing = is_needed
	_choosing_for = who


func _refresh_button() -> void:
	if _view == null:
		return

	var awake := _view.awake()
	next_button.disabled = false
	skip_button.visible = _is_choosing
	next_button.visible = _has_next_step()
	if _is_choosing:
		next_button.disabled = _table.selection.size() != awake["pick_count"]
		next_button.text = "Choose for %s" % Wording.player_name(awake["player"], _view)
	elif not awake.is_empty():
		next_button.text = "Tell %s" % Wording.player_name(awake["player"], _view)
	elif not _view.to_wake().is_empty():
		next_button.text = "Wake %s" % _with_role(_view.to_wake()[0])
	else:
		next_button.text = _next_step()


func _has_next_step() -> bool:
	# One thing at a time
	if not _view.question().is_empty() or actions.is_choosing():
		return false
	if _view.winner() != Winners.NONE:
		return not DayWording.is_all_revealed(_view)
	return Wording.NEXT_STEPS.has(_view.phase())


func _next_step() -> String:
	if _view.winner() != Winners.NONE:
		return "Show all roles"
	var doomed: StringName = _view.day().get("will_be_executed", &"")
	if _view.phase() == Phases.NOMINATIONS and doomed != &"":
		return "Execute %s" % Wording.player_name(doomed, _view)
	return Wording.NEXT_STEPS.get(_view.phase(), "")


## Lets us click anyone for [member person], as long as the circle [param is_free].
func _update_people(is_free: bool) -> void:
	var had_people := not _people.is_empty()
	_people = _find_people() if is_free else []
	if _people.is_empty():
		_person = &""
		actions.close()
		# Unless something else has taken the circle by now
		if had_people and is_free:
			_table.stop_choosing()
	else:
		if not _people.has(_person):
			_person = &""
		actions.update(_view, _person, true)
		_offer_people()
	_show_person()


## Everyone, as we can at least write a note about them. Once every role is shown, that's of no use.
func _find_people() -> Array:
	if _view.phase() == Phases.SETUP or DayWording.is_all_revealed(_view):
		return []
	return _view.players().map(func(p: Dictionary) -> StringName: return p["id"])


func _is_offline(id: StringName) -> bool:
	var member := _room.member_by_id(id)
	return member != null and not member.is_online


func _offer_people() -> void:
	if not actions.is_choosing():
		_table.choose(1, _people, [_person] if _person != &"" else [])


func _show_person() -> void:
	person.visible = _person != &""
	if _person == &"":
		return

	var player := _view.player(_person)
	gone_button.visible = (
		_view.winner() == Winners.NONE and _is_offline(_person) and not actions.is_choosing()
	)
	reveal_button.visible = _view.winner() != Winners.NONE and player["role"] == &""
	person_label.text = "%s:" % player["name"]
	note.visible = not actions.is_choosing()
	note.show_note(_person, player["name"], _note_about(_person))


func _note_about(id: StringName) -> String:
	for page: Dictionary in _view.grimoire():
		if page["player"] == id:
			return page["note"]
	return ""


func _on_selected() -> void:
	if not _people.is_empty() and not actions.is_choosing():
		_person = _table.selection[0] if not _table.selection.is_empty() else &""
		actions.update(_view, _person, true)
		_show_person()
	order.text = _order() if _view != null and _view.question().is_empty() else ""
	order.visible = order.text != ""
	_refresh_button()


func _on_started() -> void:
	_show_person()
	_refresh_button()


## The player we clicked is done choosing, or we cancelled it.
func _on_stopped() -> void:
	if not _people.is_empty():
		_offer_people()
	_show_person()
	_refresh_button()


func _on_written(id: StringName, text: String) -> void:
	wanted.emit(RequestKinds.SET_NOTE, {"player": id, "text": text})


func _on_gone() -> void:
	var text := "Mark %s as gone? They can only watch if they return."
	var who := Wording.player_name(_person, _view)
	wanted_if_sure.emit(text % who, "Mark as gone", RequestKinds.MARK_GONE, {"member": _person})


func _on_next() -> void:
	var awake := _view.awake()
	if _is_choosing:
		var names := Wording.join(_table.selection.map(Wording.player_name.bind(_view)))
		var data := {"player": awake["player"], "targets": _table.selection.duplicate()}
		var who := Wording.player_name(awake["player"], _view)
		var text := "Choose %s for %s?" % [names, who]
		wanted_if_sure.emit(text, "Choose", RequestKinds.PICK, data)
	elif not awake.is_empty():
		wanted.emit(RequestKinds.GIVE_INFO, {})
	elif not _view.to_wake().is_empty():
		_wake_next(&"")
	elif _view.winner() != Winners.NONE:
		wanted_if_sure.emit("Show everyone's role?", "Show", RequestKinds.REVEAL_ROLES, {})
	else:
		wanted.emit(RequestKinds.NEXT_PHASE, {"phase": _view.phase()})


## Lets [param player], who is awake, sleep without choosing.
func skip(player: StringName) -> void:
	_wake_next(player)


## Says who is awake now, or empty, so that a double click doesn't skip anyone.
func _wake_next(awake: StringName) -> void:
	_is_waking = true
	_slept_after = awake
	wanted.emit(RequestKinds.WAKE_NEXT, {"awake": awake})


func _on_skip() -> void:
	skip_wanted.emit(_view.awake()["player"])


func _on_answered(number: int, answer: Variant) -> void:
	wanted.emit(RequestKinds.CONFIRM, {"question": number, "answer": answer})


func _on_sent_back(number: int) -> void:
	wanted.emit(RequestKinds.SEND_BACK, {"question": number})
