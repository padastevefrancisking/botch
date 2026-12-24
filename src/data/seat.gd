class_name Seat
extends RefCounted

## A place at the table before the game starts: who sits there, and the role they'll get.

var player_id: StringName
var display_name: String
var peer_id: int
## Null until the Storyteller picks one.
var role: RoleDef


func _init(p_id: StringName, p_name: String, p_peer_id: int) -> void:
	self.player_id = p_id
	self.display_name = p_name
	self.peer_id = p_peer_id
