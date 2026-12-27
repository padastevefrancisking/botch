class_name SettingsPanel
extends Control

## Lets someone change their [Settings] over the current screen (MENU-02). Everything works and is
## saved at once, so there is no Save button.

@export var panel: Control
@export var music_slider: Slider
@export var music_label: Label
@export var sounds_slider: Slider
@export var sounds_label: Label
@export var full_screen_box: CheckBox
@export var animations_box: CheckBox
@export var back_button: Button

var _settings: Settings


func setup(settings: Settings) -> void:
	_settings = settings
	music_slider.value_changed.connect(_on_music_changed)
	sounds_slider.value_changed.connect(_on_sounds_changed)
	full_screen_box.toggled.connect(_on_full_screen_toggled)
	animations_box.toggled.connect(_on_animations_toggled)
	back_button.pressed.connect(hide)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		hide()


func open() -> void:
	music_slider.set_value_no_signal(_settings.music_volume * 100.0)
	sounds_slider.set_value_no_signal(_settings.sounds_volume * 100.0)
	full_screen_box.set_pressed_no_signal(_settings.is_full_screen)
	animations_box.set_pressed_no_signal(_settings.has_fewer_animations)
	_show_volumes()
	show()
	UiTween.appear(panel)
	back_button.grab_focus()


func _show_volumes() -> void:
	music_label.text = "%d%%" % music_slider.value
	sounds_label.text = "%d%%" % sounds_slider.value


func _use() -> void:
	_settings.apply()
	_settings.store()


func _on_music_changed(value: float) -> void:
	_settings.music_volume = value / 100.0
	_show_volumes()
	_use()


func _on_sounds_changed(value: float) -> void:
	_settings.sounds_volume = value / 100.0
	_show_volumes()
	_use()


func _on_full_screen_toggled(is_on: bool) -> void:
	_settings.is_full_screen = is_on
	_use()


func _on_animations_toggled(is_on: bool) -> void:
	_settings.has_fewer_animations = is_on
	_use()
