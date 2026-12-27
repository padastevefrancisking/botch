class_name PhaseRow
extends HBoxContainer

## How long one phase lasts, in [PhaseLengths].

signal changed(seconds: float)

@export var title: Label
@export var less_button: Button
## Minutes and seconds, such as "2:30". A number on its own means minutes.
@export var edit: LineEdit
@export var more_button: Button

var _seconds := 0.0


func _ready() -> void:
	less_button.pressed.connect(_on_step.bind(false))
	more_button.pressed.connect(_on_step.bind(true))
	edit.text_submitted.connect(edit.release_focus.unbind(1))
	edit.focus_exited.connect(_on_typed)


func update(seconds: float, can_change: bool) -> void:
	_seconds = seconds
	less_button.visible = can_change
	more_button.visible = can_change
	less_button.disabled = seconds <= Phases.MIN_SECONDS
	more_button.disabled = seconds >= Phases.MAX_SECONDS
	edit.editable = can_change
	# Not while they are typing in it
	if not edit.has_focus() or not can_change:
		edit.text = write(seconds)


## Such as "2:30".
static func write(seconds: float) -> String:
	var whole := roundi(seconds)
	return "%d:%02d" % [whole / 60, whole % 60]


## The other way round. -1 if it makes no sense.
static func read(text: String) -> float:
	var parts := text.strip_edges().split(":")
	if parts.size() > 2 or not parts[0].is_valid_float() or parts[0].to_float() < 0:
		return -1.0
	if parts.size() == 1:
		return parts[0].to_float() * 60
	if not parts[0].is_valid_int() or not parts[1].is_valid_int() or parts[1].to_int() < 0:
		return -1.0
	return parts[0].to_int() * 60.0 + parts[1].to_int()


func _set_seconds(seconds: float) -> void:
	seconds = clampf(seconds, Phases.MIN_SECONDS, Phases.MAX_SECONDS)
	edit.text = write(seconds)
	if seconds != _seconds:
		_seconds = seconds
		changed.emit(seconds)


func _on_typed() -> void:
	var typed := read(edit.text)
	# Left as it was, or something that isn't a time
	if edit.text == write(_seconds) or typed < 0:
		edit.text = write(_seconds)
	else:
		_set_seconds(typed)


## To the next round number, in larger steps for longer phases.
func _on_step(is_more: bool) -> void:
	var step := 60.0
	if _seconds < 60 or (_seconds == 60 and not is_more):
		step = 5.0
	elif _seconds < 600 or (_seconds == 600 and not is_more):
		step = 30.0
	if is_more:
		_set_seconds((floorf(_seconds / step) + 1) * step)
	else:
		_set_seconds((ceilf(_seconds / step) - 1) * step)
