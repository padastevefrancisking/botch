class_name PlayerPanel
extends VBoxContainer

## What a player does and learns at night. Looks the same for everyone who sleeps, whatever happens
## meanwhile (RULE-12).

signal chosen(targets: Array[StringName])

@export var prompt: Label
@export var choose_button: Button
@export var learned: Control
@export var learned_label: Label
@export var read_button: Button

var _table: PlayerTable
var _view: GameView
var _my_id: StringName
var _was_waiting := false
var _is_choosing := false
## What we have read and put away, each with the number of its night.
var _read := []


func setup(table: PlayerTable) -> void:
	_table = table
	table.selection_changed.connect(_refresh_button)
	choose_button.pressed.connect(func() -> void: chosen.emit(_table.selection.duplicate()))
	read_button.pressed.connect(_on_read)


## A new game.
func open() -> void:
	_read = []
	_was_waiting = false
	_stop_choosing()


func update(view: GameView, my_id: StringName) -> void:
	_view = view
	_my_id = my_id
	var is_awake: bool = not view.awake().is_empty() and view.awake()["player"] == my_id
	var waiting := view.waiting()
	var is_waiting: bool = is_awake and not waiting.is_empty()

	prompt.text = _prompt(is_awake, waiting)
	if is_awake and not is_waiting and view.awake()["pick_count"] > 0:
		if _was_waiting:
			prompt.text = "The Storyteller asks you to choose again."
		_start_choosing(view.awake())
	else:
		_stop_choosing()
	# Stays until they are asleep, or a new pick waits
	_was_waiting = is_waiting or (_was_waiting and is_awake)
	prompt.visible = prompt.text != ""
	_refresh_button()
	_show_learned()


func _prompt(is_awake: bool, waiting: Dictionary) -> String:
	if not Phases.is_night(_view.phase()):
		return ""
	if not is_awake:
		return "It's night. Everyone is asleep."
	if not waiting.is_empty():
		var names: Array = waiting["targets"].map(Wording.player_name.bind(_view))
		return "You chose %s. Wait for the Storyteller." % Wording.join(names)
	if _view.awake()["pick_count"] == 0:
		return "You are awake. Wait for the Storyteller."
	return "You are awake. " + Wording.PICKS.get(_view.role_id(), "Choose a player.")


## Only once, so that nothing chosen is lost when something else changes.
func _start_choosing(awake: Dictionary) -> void:
	if not _is_choosing:
		_is_choosing = true
		_table.choose(awake["pick_count"], awake["targets"])


func _stop_choosing() -> void:
	if _is_choosing:
		_is_choosing = false
		_table.stop_choosing()


func _refresh_button() -> void:
	choose_button.visible = _is_choosing
	if not _is_choosing:
		return

	var count: int = _view.awake()["pick_count"]
	choose_button.disabled = _table.selection.size() != count
	choose_button.text = "Choose 1 player" if count == 1 else "Choose %d players" % count
	if not choose_button.disabled:
		var names := _table.selection.map(Wording.player_name.bind(_view))
		choose_button.text = "Choose %s" % Wording.join(names)


## What we learned in the last night and haven't put away yet.
func _news() -> Array:
	var out := []
	for entry in _view.log_entries:
		var is_night: bool = entry.kind == LogKinds.PHASE and entry.data["phase"] == Phases.NIGHT
		if is_night:
			out.clear()
		if entry.kind == LogKinds.TOLD and entry.data["info"]["receiver"] == _my_id:
			out.append([_view.night_number(), entry.data["info"]])
	return out.filter(func(news: Array) -> bool: return not _read.has(news))


func _show_learned() -> void:
	var news := _news()
	learned.visible = not news.is_empty()
	learned_label.text = "\n".join(
		news.map(func(n: Array) -> String: return Wording.info(n[1], _view))
	)


func _on_read() -> void:
	_read.append_array(_news())
	_show_learned()
