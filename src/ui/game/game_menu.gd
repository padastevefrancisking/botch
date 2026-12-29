class_name GameMenu
extends Overlay

## The way out of the game, and to the settings (MENU-02).

@export var settings_button: Button
@export var leave_button: Button


func _ready() -> void:
	super()
	settings_button.pressed.connect(hide)
	leave_button.pressed.connect(hide)
