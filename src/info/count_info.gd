class_name CountInfo
extends RevealInfo
## "N of these players are <reveal>". An empty [member among] means everyone in play.

var count: int
var among: Array[PlayerState]


func _init(
	p_receiver: PlayerState, p_reveal: Reveal, p_count: int, p_among: Array[PlayerState]
) -> void:
	super(p_receiver, p_reveal)
	self.count = p_count
	self.among = p_among


func kind() -> StringName:
	return InfoKinds.COUNT


func to_view() -> Dictionary:
	var view := super()
	view["count"] = count
	view["among"] = PlayerState.ids(among)
	return view
