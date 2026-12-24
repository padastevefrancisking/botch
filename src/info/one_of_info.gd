class_name OneOfInfo
extends RevealInfo

## "One of [member among] is the [member reveal]." Built by [OneOfForm].

## Everyone shown, sorted by seat so the order doesn't give away who the match is.
var among: Array[PlayerState]


func _init(p_receiver: PlayerState, p_reveal: Reveal, p_among: Array[PlayerState]) -> void:
	super(p_receiver, p_reveal)
	self.among = p_among


func kind() -> StringName:
	return InfoKinds.ONE_OF


func to_view() -> Dictionary:
	var view := super()
	view["among"] = PlayerState.ids(among)
	return view
