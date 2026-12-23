class_name HeirQuery
extends Query

## The Demon just died: does anyone have to take over? Asked by the Demon's own ability.

var demon: PlayerState
## Who becomes the new Demon, or null. Set by the Scarlet Woman.
var heir: PlayerState


func _init(p_demon: PlayerState) -> void:
	self.demon = p_demon
