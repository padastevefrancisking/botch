class_name Overlay
extends Control

## A panel over the current screen, which stays dark behind it. Closes with its back button or
## Escape.

@export var panel: Control
@export var back_button: Button


func _ready() -> void:
	back_button.pressed.connect(hide)


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		hide()


func open() -> void:
	show()
	UiTween.appear(panel)
	back_button.grab_focus()
