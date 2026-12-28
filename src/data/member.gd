class_name Member
extends RefCounted

## One person in a [Room], whether they play, tell the story or watch.

## Who they are in this room, and in the game if they play: the same id as [member PlayerState.id].
var id: StringName
var display_name: String
## Their network connection. Only the host knows it.
var peer_id: int
## Their character on the map, a [Looks] id. The [Room] gives them one when they join.
var look: StringName
## False while their seat is held, after their connection dropped (NET-06).
var is_online := true


func _init(p_id: StringName, p_name: String, p_peer_id := 0) -> void:
	self.id = p_id
	self.display_name = p_name
	self.peer_id = p_peer_id


## What everyone in the room may see.
func to_view() -> Dictionary:
	return {
		"id": self.id,
		"name": self.display_name,
		"look": self.look,
		"is_online": self.is_online,
	}
