class_name Seat
extends RefCounted

## A place at the table before the game starts: who sits there, and the role they'll get.

var player_id: StringName
var display_name: String
## Null until the Storyteller picks one.
var role: RoleDef


func _init(p_id: StringName, p_name: String) -> void:
	self.player_id = p_id
	self.display_name = p_name
