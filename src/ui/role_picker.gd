class_name RolePicker
extends Control

## Every role, by team, for the Storyteller to give to the chosen player (LOB-04). Shows how many
## of each team are given out and needed, and who has each role.

## Empty to take their role back.
signal role_chosen(role_id: StringName)
signal closed

## By [enum Teams.Kind].
const TITLES := ["Townsfolk", "Outsiders", "Minions", "Demon"]

## By [enum Teams.Kind], like [member lists].
@export var counts: Array[Label]
@export var lists: Array[VBoxContainer]
## Who gets the role.
@export var player_label: Label
@export var none_button: Button
@export var done_button: Button

var _buttons: Dictionary[StringName, Button] = {}


func _ready() -> void:
	for role in RoleDef.load_all():
		_add_role(role)
	none_button.pressed.connect(role_chosen.emit.bind(&""))
	done_button.pressed.connect(closed.emit)


## [param seat] is the chosen player's place in [param setup].
func update(setup: GameSetup, seat: Seat) -> void:
	player_label.text = seat.display_name
	var needed := setup.needed()
	for team in Teams.ALL:
		var text := "%s  %d" % [TITLES[team], setup.picked(team)]
		# There is nothing to aim for with too few players
		if needed.has(team):
			text += " of %d" % needed[team]
		var is_right: bool = needed.get(team) == setup.picked(team)
		counts[team].text = text
		counts[team].theme_type_variation = &"Faint" if is_right else &"Notice"

	for role_id in _buttons:
		_show_role(role_id, setup, seat)
	none_button.disabled = seat.role == null


func button(role_id: StringName) -> Button:
	return _buttons[role_id]


func _add_role(role: RoleDef) -> void:
	var added := Button.new()
	added.theme_type_variation = &"Row"
	added.toggle_mode = true
	added.alignment = HORIZONTAL_ALIGNMENT_LEFT
	added.clip_text = true
	added.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	added.pressed.connect(_on_role_pressed.bind(role.id))
	lists[role.team].add_child(added)
	_buttons[role.id] = added


func _show_role(role_id: StringName, setup: GameSetup, seat: Seat) -> void:
	var shown := _buttons[role_id]
	shown.text = RoleDef.load_by_id(role_id).display_name
	shown.tooltip_text = ""
	shown.set_pressed_no_signal(seat.role != null and seat.role.id == role_id)
	for other in setup.seats:
		if other != seat and other.role != null and other.role.id == role_id:
			shown.text += " (%s)" % other.display_name
			shown.tooltip_text = "%s has this role. They will swap." % other.display_name


## It only looks chosen once the host says so.
func _on_role_pressed(role_id: StringName) -> void:
	var pressed := _buttons[role_id]
	pressed.set_pressed_no_signal(not pressed.button_pressed)
	role_chosen.emit(role_id)
