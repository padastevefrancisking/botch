class_name LookButton
extends Button

## One character in the [LookPicker].

const TAKEN_ALPHA := 0.45

@export var figure: LookFigure


func _ready() -> void:
	for changed: Signal in [mouse_entered, focus_entered]:
		changed.connect(_show_effect.bind(true))
	for changed: Signal in [mouse_exited, focus_exited]:
		changed.connect(_show_effect.bind(false))


## [param owner_name] is who else has this character, or empty.
func update(is_ours: bool, owner_name: String) -> void:
	set_pressed_no_signal(is_ours)
	disabled = owner_name != ""
	tooltip_text = "%s has this character." % owner_name if disabled else ""
	# Some characters are grey already
	figure.modulate.a = TAKEN_ALPHA if disabled else 1.0
	_show_effect(false)


func _show_effect(is_pointed_at: bool) -> void:
	figure.effect = LookFigure.Effect.NONE
	if disabled:
		figure.effect = LookFigure.Effect.GREY
	elif button_pressed or is_pointed_at or is_hovered() or has_focus(true):
		figure.effect = LookFigure.Effect.OUTLINE
