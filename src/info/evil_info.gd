class_name EvilInfo
extends Info

## "These players are evil with you." Built by [EvilForm].

var demon: PlayerState
## The Minions other than the receiver. Only who they are, not which Minion.
var minions: Array[PlayerState]
## Good roles that aren't in play, for the Demon to bluff as. Empty for a Minion.
var bluffs: Array[RoleDef]


func _init(
	p_receiver: PlayerState,
	p_demon: PlayerState,
	p_minions: Array[PlayerState],
	p_bluffs: Array[RoleDef]
) -> void:
	super(p_receiver)
	self.demon = p_demon
	self.minions = p_minions
	self.bluffs = p_bluffs


func kind() -> StringName:
	return InfoKinds.EVIL


func to_view() -> Dictionary:
	var view := super()
	view["demon"] = self.demon.id
	view["minions"] = PlayerState.ids(self.minions)
	view["bluffs"] = self.bluffs.map(func(r: RoleDef) -> StringName: return r.id)
	return view
