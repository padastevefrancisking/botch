class_name GrimoireInfo
extends Info

## Everything the Storyteller knows, as shown to the Spy. Built by [GrimoireForm]. It has no
## [member reveal], because it isn't about one thing.

## One entry per player, in seat order.
var entries: Array[GrimoireEntry]


func _init(p_receiver: PlayerState, p_entries: Array[GrimoireEntry]) -> void:
	super(p_receiver, null)
	self.entries = p_entries


func kind() -> StringName:
	return InfoKinds.GRIMOIRE


## Doesn't call super(), which needs a reveal.
func to_view() -> Dictionary:
	var pages := self.entries.map(func(e: GrimoireEntry) -> Dictionary: return e.to_view())
	return {"kind": self.kind(), "receiver": self.receiver.id, "entries": pages}
