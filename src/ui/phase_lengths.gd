class_name PhaseLengths
extends Control

## How long each phase lasts, over the lobby (ST-02). Everyone can look, and only the Storyteller
## can change it.

signal length_chosen(phase: StringName, seconds: float)

const ROW := preload("res://scenes/ui/phase_row.tscn")

@export var panel: Control
@export var list: VBoxContainer
@export var usual_button: Button
@export var back_button: Button

var _rows: Dictionary[StringName, PhaseRow] = {}


func _ready() -> void:
	for phase in Phases.DEFAULT_SECONDS:
		var added: PhaseRow = ROW.instantiate()
		added.title.text = Messages.phase_name(phase)
		added.changed.connect(func(seconds: float) -> void: length_chosen.emit(phase, seconds))
		list.add_child(added)
		_rows[phase] = added
	usual_button.pressed.connect(_on_usual)
	back_button.pressed.connect(hide)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		hide()


func open() -> void:
	show()
	UiTween.appear(panel)
	back_button.grab_focus()


func update(phase_seconds: Dictionary[StringName, float], can_change: bool) -> void:
	for phase in _rows:
		_rows[phase].update(phase_seconds[phase], can_change)
	usual_button.visible = can_change
	usual_button.disabled = phase_seconds == Phases.DEFAULT_SECONDS


func row(phase: StringName) -> PhaseRow:
	return _rows[phase]


func _on_usual() -> void:
	for phase in Phases.DEFAULT_SECONDS:
		length_chosen.emit(phase, Phases.DEFAULT_SECONDS[phase])
