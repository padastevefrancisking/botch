class_name PhaseBar
extends HBoxContainer

## Says which part of the game it is, how much time is left if that part has a timer (RULE-13), and
## what the Storyteller tells everyone (ST-07). They can also change the time here (ST-05).

signal wanted(kind: StringName, data: Dictionary)

const STEP_SECONDS := 30.0

@export var phase_label: Label
@export var time_label: Label
## Only for the Storyteller, while there is a timer.
@export var controls: Control
@export var less_button: Button
@export var more_button: Button
@export var pause_button: Button
@export var reset_button: Button
@export var announcement_label: Label

var _view: GameView
## How many announcements there were.
var _heard := 0


func _ready() -> void:
	less_button.pressed.connect(_on_change.bind(-STEP_SECONDS))
	more_button.pressed.connect(_on_change.bind(STEP_SECONDS))
	pause_button.pressed.connect(_on_pause)
	reset_button.pressed.connect(func() -> void: wanted.emit(RequestKinds.RESTART_TIMER, {}))


func _process(_delta: float) -> void:
	if _view != null:
		_show_time()


func update(view: GameView, is_storyteller: bool) -> void:
	_view = view
	phase_label.text = _title()
	controls.visible = is_storyteller and view.has_timer()
	pause_button.text = "Resume" if view.is_timer_paused() else "Pause"
	_show_time()
	_show_announcement()


func _title() -> String:
	var phase := _view.phase()
	if phase == Phases.SETUP:
		return "The Storyteller is preparing"
	if phase == Phases.FIRST_NIGHT:
		return "First night"
	if phase == Phases.NIGHT:
		return "Night %d" % _view.night_number()
	if phase == Phases.GAME_OVER:
		return "The game is over"
	return "Day %d: %s" % [_view.night_number(), Messages.phase_name(phase)]


func _show_time() -> void:
	time_label.text = ""
	time_label.theme_type_variation = &"Notice"
	if not _view.has_timer():
		return

	var left := _view.time_left()
	less_button.disabled = left <= Phases.MIN_SECONDS
	pause_button.disabled = left <= 0
	if left <= 0:
		time_label.text = "Time's up"
		time_label.theme_type_variation = &"Error"
		return
	# Rounded up, so that 0:00 is never shown while there is still time
	time_label.text = PhaseRow.write(ceilf(left))
	if _view.is_timer_paused():
		time_label.text += " (paused)"


## The last one, until the next phase begins.
func _show_announcement() -> void:
	var last: StringName
	var count := 0
	for entry in _view.log_entries:
		if entry.kind == LogKinds.PHASE or entry.kind == LogKinds.GAME_OVER:
			last = &""
		elif entry.kind == LogKinds.ANNOUNCED:
			last = entry.data["announcement"]
			count += 1

	announcement_label.text = ""
	if last != &"":
		announcement_label.text = "Storyteller: %s" % Messages.ANNOUNCEMENTS[last]
		if count > _heard:
			UiTween.appear(announcement_label)
	_heard = count


func _on_change(seconds: float) -> void:
	wanted.emit(RequestKinds.CHANGE_TIMER, {"seconds": seconds})


func _on_pause() -> void:
	wanted.emit(RequestKinds.PAUSE_TIMER, {"is_paused": not _view.is_timer_paused()})
