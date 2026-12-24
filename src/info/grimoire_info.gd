class_name GrimoireInfo
extends Info

## Everything the Storyteller knows, as shown to the Spy. Built by [GrimoireForm].

## One entry per player, in seat order.
var entries: Array[GrimoireEntry]


func _init(p_receiver: PlayerState, p_entries: Array[GrimoireEntry]) -> void:
	super(p_receiver)
	self.entries = p_entries


func kind() -> StringName:
	return InfoKinds.GRIMOIRE


func to_view() -> Dictionary:
	var view := super()
	view["entries"] = self.entries.map(func(e: GrimoireEntry) -> Dictionary: return e.to_view())
	return view
