class_name LookPicker
extends Control

## Every character, to choose your own from (LOB-09). Those that others have are grey.

signal look_chosen(look: StringName)
signal closed

const BUTTON := preload("res://scenes/ui/look_button.tscn")

@export var grid: GridContainer
## The one that is pointed at, or our own.
@export var portrait: TextureRect
@export var done_button: Button

var _buttons: Dictionary[StringName, LookButton] = {}
var _ours: StringName
var _pointed_at: StringName


func _ready() -> void:
	for look in Looks.ALL:
		_add_look(look)
	done_button.pressed.connect(closed.emit)


func update(members: Array[Member], my_id: StringName) -> void:
	var owners: Dictionary[StringName, String] = {}
	for member in members:
		if member.id == my_id:
			_ours = member.look
		else:
			owners[member.look] = member.display_name

	for look in _buttons:
		_buttons[look].update(look == _ours, owners.get(look, ""))
	_show_portrait()


func button(look: StringName) -> LookButton:
	return _buttons[look]


func _add_look(look: StringName) -> void:
	var added: LookButton = BUTTON.instantiate()
	added.figure.look = look
	added.pressed.connect(_on_look_pressed.bind(look))
	for changed: Signal in [added.mouse_entered, added.focus_entered]:
		changed.connect(_on_pointed_at.bind(look))
	for changed: Signal in [added.mouse_exited, added.focus_exited]:
		changed.connect(_on_left.bind(look))
	grid.add_child(added)
	_buttons[look] = added


func _show_portrait() -> void:
	var look := _pointed_at if _pointed_at != &"" else _ours
	portrait.texture = Looks.portrait(look) if look != &"" else null


func _on_pointed_at(look: StringName) -> void:
	_pointed_at = look
	_show_portrait()


## Clicking one takes the focus from another, which mustn't hide the one under the mouse.
func _on_left(look: StringName) -> void:
	if _pointed_at == look:
		_pointed_at = &""
	_show_portrait()


## It only looks chosen once the host says so.
func _on_look_pressed(look: StringName) -> void:
	var pressed := _buttons[look]
	pressed.set_pressed_no_signal(look == _ours)
	look_chosen.emit(look)
