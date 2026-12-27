class_name MainMenu
extends Control

## Where the game opens: enter a name, then create a room or join one with its code (MENU-01).

@export var panel: Control
@export var name_edit: LineEdit
@export var code_edit: LineEdit
@export var create_button: Button
@export var join_button: Button
## Only there if we were in a room that may still be open (NET-11).
@export var return_button: Button
@export var cancel_button: Button
@export var settings_button: Button
@export var credits_button: Button
@export var quit_button: Button
@export var message: Label
@export var fog: Fog
## So people can see that they have the same version (MENU-04).
@export var version_label: Label

var _network: Main.NetworkScript
var _new_transport: Callable
var _settings: Settings
var _is_connecting := false


func setup(network: Main.NetworkScript, new_transport: Callable, settings: Settings) -> void:
	_network = network
	_new_transport = new_transport
	_settings = settings
	version_label.text = ProjectSettings.get_setting("application/config/version")
	name_edit.max_length = RoomLimits.NAME_LENGTH
	name_edit.text = settings.player_name
	# A browser closes its own tabs
	quit_button.visible = not OS.has_feature("web")

	name_edit.text_changed.connect(_on_text_changed)
	code_edit.text_changed.connect(_on_text_changed)
	code_edit.text_submitted.connect(_on_code_submitted)
	create_button.pressed.connect(_on_create)
	join_button.pressed.connect(_on_join)
	return_button.pressed.connect(_on_return)
	cancel_button.pressed.connect(_network.stop_connecting)
	quit_button.pressed.connect(get_tree().quit)


func open() -> void:
	UiTween.appear(panel)


## Whatever we were connecting to is over.
func refresh() -> void:
	_is_connecting = false
	message.text = ""
	_update_buttons()


func show_refusal(text: String) -> void:
	message.text = text
	UiTween.wobble(message)


func is_connecting() -> bool:
	return _is_connecting


func _update_buttons() -> void:
	var has_name := name_edit.text.strip_edges() != ""
	name_edit.editable = not _is_connecting
	code_edit.editable = not _is_connecting
	create_button.disabled = _is_connecting or not has_name
	join_button.disabled = _is_connecting or not has_name or _code() == ""
	return_button.disabled = _is_connecting
	return_button.visible = _network.saved.exists()
	cancel_button.visible = _is_connecting


## Codes only have capitals, but people type them in any way.
func _code() -> String:
	return code_edit.text.strip_edges().to_upper()


## Call it before connecting, because the answer may come at once.
func _start_connecting() -> void:
	_is_connecting = true
	message.text = "Connecting..."
	_update_buttons()


func _remember_name() -> void:
	_settings.player_name = name_edit.text.strip_edges()
	_settings.store()


func _on_text_changed(_text: String) -> void:
	_update_buttons()


func _on_code_submitted(_text: String) -> void:
	if not join_button.disabled:
		_on_join()


func _on_create() -> void:
	_remember_name()
	_start_connecting()
	_network.host_room(_new_transport.call(), name_edit.text)


func _on_join() -> void:
	_remember_name()
	_start_connecting()
	_network.join_room(_new_transport.call(), _code(), name_edit.text)


func _on_return() -> void:
	_start_connecting()
	_network.return_to_room(_new_transport.call())
