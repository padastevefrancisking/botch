class_name OneOfInfo
extends Info

## "One of [member among] is the [member reveal]." Built by [OneOfForm].

## Everyone shown, sorted by seat so the order doesn't give away who the match is.
var among: Array[PlayerState]
## The team the question is about.
var team: Teams.Kind


func _init(
	p_receiver: PlayerState, p_reveal: Reveal, p_among: Array[PlayerState], p_team: Teams.Kind
) -> void:
	self.receiver = p_receiver
	self.reveal = p_reveal
	self.among = p_among
	self.team = p_team


func kind() -> StringName:
	return InfoKinds.ONE_OF


## None: the Storyteller already chose between true and false answers in [OneOfForm].
func false_versions() -> Array[Info]:
	return []


func to_view() -> Dictionary:
	return {
		"kind": self.kind(),
		"receiver": self.receiver.id,
		"reveal_kind": self.reveal.kind(),
		"reveal_id": self.reveal.id(),
		"team": Teams.get_id(self.team),
		"among": self.among.map(func(p: PlayerState) -> StringName: return p.id),
	}
