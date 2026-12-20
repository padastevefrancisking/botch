class_name PairInfo
extends Info

var count: int


func _init(p_receiver: PlayerState, p_reveal: Reveal, p_count: int) -> void:
	super(p_receiver, p_reveal)
	self.count = p_count


func kind() -> StringName:
	return InfoKinds.PAIR


func to_view() -> Dictionary:
	var view := super()
	view["count"] = count
	return view
