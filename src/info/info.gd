@abstract class_name Info
extends RefCounted

## A finished message for one player. An [InfoForm] decides what it says.

var receiver: PlayerState


func _init(p_receiver: PlayerState) -> void:
	self.receiver = p_receiver


@abstract func kind() -> StringName


## What the receiver's machine gets: ids and numbers only. Shapes add their own.
func to_view() -> Dictionary:
	return {"kind": self.kind(), "receiver": self.receiver.id}


static func _player_ids(among: Array[PlayerState]) -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(among.map(func(p: PlayerState) -> StringName: return p.id))
	return ids
