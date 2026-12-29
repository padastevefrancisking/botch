class_name YesNoInfo
extends RevealInfo

## "Is any of [member among] the [member reveal]?" Built by [YesNoForm].

var among: Array[PlayerState]
var yes: bool


func _init(
	p_receiver: PlayerState, p_reveal: Reveal, p_among: Array[PlayerState], p_yes: bool
) -> void:
	super(p_receiver, p_reveal)
	self.among = p_among
	self.yes = p_yes


func kind() -> StringName:
	return InfoKinds.YES_NO


func to_view() -> Dictionary:
	var view := super()
	view["yes"] = self.yes
	view["among"] = PlayerState.ids(self.among)
	return view
