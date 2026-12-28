class_name IdentityInfo
extends RevealInfo

## "[member subject] is the [member reveal]." Built by [IdentityForm].

var subject: PlayerState


func _init(p_receiver: PlayerState, p_reveal: Reveal, p_subject: PlayerState) -> void:
	super(p_receiver, p_reveal)
	self.subject = p_subject


func kind() -> StringName:
	return InfoKinds.IDENTITY


func to_view() -> Dictionary:
	var view := super()
	view["subject"] = subject.id
	return view
