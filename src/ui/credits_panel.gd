class_name CreditsPanel
extends Control

## Who made what the game is built from (MENU-03).

@export var panel: Control
@export var back_button: Button


func _ready() -> void:
	back_button.pressed.connect(hide)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		hide()


func open() -> void:
	show()
	UiTween.appear(panel)
	back_button.grab_focus()
