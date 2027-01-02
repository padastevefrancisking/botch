class_name PlayerPanel
extends VBoxContainer

## What a player does and learns. At night, it looks the same for everyone who sleeps, whatever
## happens meanwhile (RULE-12).

## Who we pick at night.
signal chosen(targets: Array[StringName])
## See [DayActions].
signal wanted(kind: StringName, data: Dictionary)
signal wanted_if_sure(question: String, yes: String, kind: StringName, data: Dictionary)

@export var prompt: Label
@export var choose_button: Button
@export var actions: DayActions
## Who the Butler's Master is, during a vote. It doesn't stop them from voting.
@export var reminder: Label
@export var learned: Control
@export var learned_label: Label
@export var read_button: Button

var _table: PlayerTable
var _view: GameView
var _my_id: StringName
var _has_storyteller := true
var _was_waiting := false
var _is_choosing := false
## What we have read and put away, each with the number of its night.
var _read := []
## What we wait for by day, and how much we had done before it. See [method GameView.waiting].
var _deed := {}
var _deeds := 0
## The phase in which the Storyteller sent our nomination or claim back.
var _sent_back_in: StringName


func setup(table: PlayerTable) -> void:
	_table = table
	table.selection_changed.connect(_refresh_button)
	choose_button.pressed.connect(func() -> void: chosen.emit(_table.selection.duplicate()))
	read_button.pressed.connect(_on_read)
	actions.setup(table)
	actions.stopped.connect(table.stop_choosing)
	actions.wanted.connect(wanted.emit)
	actions.wanted_if_sure.connect(wanted_if_sure.emit)


## A new game.
func open() -> void:
	_read = []
	_was_waiting = false
	_deed = {}
	_sent_back_in = &""
	_stop_choosing()


## [param has_storyteller] is false once the Storyteller has left for good.
func update(view: GameView, my_id: StringName, has_storyteller: bool) -> void:
	_view = view
	_my_id = my_id
	_has_storyteller = has_storyteller
	var is_awake: bool = not view.awake().is_empty() and view.awake()["player"] == my_id
	var waiting := view.waiting()
	var is_waiting: bool = is_awake and not waiting.is_empty()

	# Before the night takes the list of players
	actions.update(view, my_id)
	_follow_deed(waiting)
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
	reminder.text = _reminder()
	reminder.visible = reminder.text != ""
	_refresh_button()
	_show_learned()


## Whether we choose now, at night or by day, so we need the list of players.
func is_choosing() -> bool:
	return _is_choosing or actions.is_choosing()


## Whether we choose now, at night or by day, and have everyone we need. Not anymore if one of them
## leaves.
func has_choice() -> bool:
	if _is_choosing:
		return not choose_button.disabled
	return actions.is_choosing() and not actions.choose_button.disabled


func _prompt(is_awake: bool, waiting: Dictionary) -> String:
	if not Phases.is_night(_view.phase()):
		return _day_prompt(waiting)
	if not is_awake:
		return "It's night. Everyone is asleep."
	if not waiting.is_empty():
		var names: Array = waiting["targets"].map(Wording.player_name.bind(_view))
		return "You chose %s. Wait for the Storyteller." % Wording.join(names)
	if _view.awake()["pick_count"] == 0:
		return "You are awake. Wait for the Storyteller."
	return "You are awake. " + Wording.PICKS.get(_view.role_id(), "Choose a player.")


func _day_prompt(waiting: Dictionary) -> String:
	if _view.winner() != Winners.NONE:
		if DayWording.is_all_revealed(_view) or not _has_storyteller:
			return ""
		return "The Storyteller is about to show the roles."
	if not waiting.is_empty() and waiting["player"] == _my_id:
		return DayWording.of(_view) + " Wait for the Storyteller."
	if _sent_back_in == _view.phase():
		return "The Storyteller sent it back.\n" + DayWording.of(_view)
	return DayWording.of(_view)


## Notices when what we asked for by day is gone, and nothing came of it (ST-12). If whoever we
## chose left the game, the Storyteller didn't send it back.
func _follow_deed(waiting: Dictionary) -> void:
	var is_day := Phases.is_day(_view.phase())
	var deeds := DayWording.count_deeds(_my_id, _view)
	if is_day and waiting.get("player", &"") == _my_id:
		_deed = waiting
		_deeds = deeds
		_sent_back_in = &""
	elif not _deed.is_empty():
		var has_target_left: bool = _deed["targets"].any(
			func(id: StringName) -> bool: return _view.player(id).get("departed", false)
		)
		_deed = {}
		_sent_back_in = _view.phase() if deeds == _deeds and not has_target_left else &""
	elif _view.phase() != _sent_back_in or deeds != _deeds:
		# The log may arrive just after the rest, so it did happen after all
		_sent_back_in = &""


func _reminder() -> String:
	var is_voting := _view.phase() == Phases.VOTING
	if not is_voting or _view.role_id() != Roles.BUTLER or not _view.player(_my_id)["alive"]:
		return ""

	var master: StringName
	for entry in _view.log_entries:
		if entry.kind == LogKinds.PHASE and Phases.is_night(entry.data["phase"]):
			master = &""
		if entry.kind == LogKinds.PICKED and entry.data["player"] == _my_id:
			master = entry.data["targets"][0]
	if master == &"":
		return ""
	return "Your Master is %s: only vote if they do." % Wording.player_name(master, _view)


## Starts only once, so that nothing chosen is lost when something else changes.
func _start_choosing(awake: Dictionary) -> void:
	if _is_choosing:
		_table.allow(awake["targets"])
		return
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
