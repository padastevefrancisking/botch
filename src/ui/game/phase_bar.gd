class_name PhaseBar
extends HBoxContainer

## Says which part of the game it is, and how much time is left if that part has a timer (RULE-13).

@export var phase_label: Label
@export var time_label: Label

var _view: GameView


func _process(_delta: float) -> void:
	if _view != null:
		_show_time()


func update(view: GameView) -> void:
	_view = view
	phase_label.text = _title()
	_show_time()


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
	if left <= 0:
		time_label.text = "Time's up"
		time_label.theme_type_variation = &"Error"
		return
	# Rounded up, so that 0:00 is never shown while there is still time
	time_label.text = PhaseRow.write(ceilf(left))
	if _view.is_timer_paused():
		time_label.text += " (paused)"
