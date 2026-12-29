class_name PhaseLengths
extends Overlay

## How long each phase lasts, over the lobby or the game (ST-02). Everyone can look in the
## lobby, and only the Storyteller can change it.

signal length_chosen(phase: StringName, seconds: float)

const ROW := preload("res://scenes/ui/phase_row.tscn")

@export var list: VBoxContainer
@export var usual_button: Button

var _rows: Dictionary[StringName, PhaseRow] = {}


func _ready() -> void:
	super()
	for phase in Phases.DEFAULT_SECONDS:
		var added: PhaseRow = ROW.instantiate()
		added.title.text = Messages.phase_name(phase)
		added.changed.connect(func(seconds: float) -> void: length_chosen.emit(phase, seconds))
		list.add_child(added)
		_rows[phase] = added
	usual_button.pressed.connect(_on_usual)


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
