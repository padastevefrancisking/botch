class_name IdentityInfo
extends Info

var subject: PlayerState


func _init(p_receiver: PlayerState, p_reveal: Reveal, p_subject: PlayerState) -> void:
	self.receiver = p_receiver
	self.reveal = p_reveal
	self.subject = p_subject


func kind() -> StringName:
	return InfoKinds.IDENTITY


func false_versions() -> Array[Info]:
	var out: Array[Info] = []
	for alt in self.reveal.alternatives():
		out.append(IdentityInfo.new(self.receiver, alt, self.subject))
	return out


func to_view() -> Dictionary:
	return {
		"kind": self.kind(),
		"receiver": self.receiver.id,
		"reveal_kind": self.reveal.kind(),
		"reveal_id": self.reveal.id(),
		"subject": self.subject.id
	}


## The true info: what [param p_subject] looks like to the receiver, as a [param reveal_kind].
static func measure(
	p_receiver: PlayerState, reveal_kind: StringName, p_subject: PlayerState
) -> IdentityInfo:
	return IdentityInfo.new(p_receiver, Reveal.of(reveal_kind, p_subject, p_receiver), p_subject)
