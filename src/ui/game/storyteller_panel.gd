class_name StorytellerPanel
extends VBoxContainer

## Takes the Storyteller through the game: one button that names the next step, and the question to
## answer first if there is one (ST-06, ST-11).

## Asks the host for something. See [RequestKinds].
signal wanted(kind: StringName, data: Dictionary)
## The same, but only after "Are you sure?".
signal wanted_if_sure(question: String, yes: String, kind: StringName, data: Dictionary)

## How many roles that wake later are named. More would be a wall of text.
const SHOWN_ROLES := 3

@export var prompt: Label
## Who wakes later.
@export var order: Label
@export var next_button: Button
@export var skip_button: Button
@export var question: QuestionPanel

var _table: PlayerTable
var _view: GameView
var _is_choosing := false
## We just asked to wake someone, so what they learn can be asked as soon as they are awake.
var _is_waking := false
## Who was awake then, if anyone.
var _slept_after: StringName


func setup(table: PlayerTable) -> void:
	_table = table
	question.setup(table)
	table.selection_changed.connect(_refresh_button)
	next_button.pressed.connect(_on_next)
	skip_button.pressed.connect(_on_skip)
	question.answered.connect(_on_answered)
	question.sent_back.connect(_on_sent_back)


func update(view: GameView) -> void:
	_view = view
	question.update(view)
	var is_asking := not view.question().is_empty()
	_choose_for(view.awake() if not is_asking else {})

	prompt.text = "" if is_asking else _prompt()
	prompt.visible = prompt.text != ""
	order.text = "" if is_asking else _order()
	order.visible = order.text != ""
	_refresh_button()

	# Nobody has to choose anything first. Not after an undo, or that would do it again
	var awake := view.awake()
	if _is_waking and awake.get("player", _slept_after) != _slept_after:
		_is_waking = false
		if awake["pick_count"] == 0 and not is_asking:
			wanted.emit(RequestKinds.GIVE_INFO, {})


func _prompt() -> String:
	var awake := _view.awake()
	if awake.is_empty():
		return ""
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
		return ""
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
	if is_needed and not _is_choosing:
		_table.choose(awake["pick_count"], awake["targets"])
	elif not is_needed and _is_choosing and _view.question().is_empty():
		_table.stop_choosing()
	_is_choosing = is_needed


func _refresh_button() -> void:
	if _view == null:
		return

	var awake := _view.awake()
	next_button.disabled = false
	skip_button.visible = _is_choosing
	next_button.visible = (_view.question().is_empty() and Wording.NEXT_STEPS.has(_view.phase()))
	if _is_choosing:
		next_button.disabled = _table.selection.size() != awake["pick_count"]
		next_button.text = "Choose for %s" % Wording.player_name(awake["player"], _view)
	elif not awake.is_empty():
		next_button.text = "Tell %s" % Wording.player_name(awake["player"], _view)
	elif not _view.to_wake().is_empty():
		next_button.text = "Wake %s" % _with_role(_view.to_wake()[0])
	else:
		next_button.text = Wording.NEXT_STEPS.get(_view.phase(), "")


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
		_start_waking()
		wanted.emit(RequestKinds.WAKE_NEXT, {})
	else:
		wanted.emit(RequestKinds.NEXT_PHASE, {})


func _start_waking() -> void:
	_is_waking = true
	_slept_after = _view.awake().get("player", &"")


func _on_skip() -> void:
	var who := Wording.player_name(_view.awake()["player"], _view)
	_start_waking()
	var text := "Let %s sleep without choosing?" % who
	wanted_if_sure.emit(text, "Skip", RequestKinds.WAKE_NEXT, {})


func _on_answered(number: int, answer: Variant) -> void:
	wanted.emit(RequestKinds.CONFIRM, {"question": number, "answer": answer})


func _on_sent_back(number: int) -> void:
	wanted.emit(RequestKinds.SEND_BACK, {"question": number})
