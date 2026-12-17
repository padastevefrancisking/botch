class_name OneOfInfo
extends Info

## "One of [member among] is the [member reveal]."

## The real match. Server-side only, never put in the view.
var subject: PlayerState
## Everyone shown, [member subject] included, sorted by seat so the order hides the subject.
var among: Array[PlayerState]
## The team the question is about. False versions only use roles on this team.
var team: Teams.Kind


func _init(
	p_receiver: PlayerState,
	p_reveal: Reveal,
	p_subject: PlayerState,
	p_among: Array[PlayerState],
	p_team: Teams.Kind
) -> void:
	self.receiver = p_receiver
	self.reveal = p_reveal
	self.subject = p_subject
	self.among = p_among
	self.team = p_team


func kind() -> StringName:
	return InfoKinds.ONE_OF


func false_versions() -> Array[Info]:
	var out: Array[Info] = []
	for alt in self.reveal.alternatives():
		if _in_team(alt):
			out.append(OneOfInfo.new(self.receiver, alt, self.subject, self.among, self.team))
	return out


func to_view() -> Dictionary:
	return {
		"kind": self.kind(),
		"receiver": self.receiver.id,
		"reveal_kind": self.reveal.kind(),
		"reveal_id": self.reveal.id(),
		"team": Teams.get_id(self.team),
		"among": self.among.map(func(p: PlayerState) -> StringName: return p.id),
	}


## The true info: [param p_subject] as [param p_receiver] sees them, shown with [param p_decoys].
static func measure(
	p_receiver: PlayerState,
	reveal_kind: StringName,
	p_subject: PlayerState,
	p_decoys: Array[PlayerState],
	p_team: Teams.Kind
) -> OneOfInfo:
	var shown: Array[PlayerState] = [p_subject]
	shown.append_array(p_decoys)
	shown.sort_custom(func(a: PlayerState, b: PlayerState) -> bool: return a.seat_no < b.seat_no)
	return OneOfInfo.new(
		p_receiver, Reveal.of(reveal_kind, p_subject, p_receiver), p_subject, shown, p_team
	)


## A role reveal must be a script role on [member team]. Other reveal kinds pass through.
func _in_team(alt: Reveal) -> bool:
	if alt.kind() != RevealKinds.ROLE:
		return true
	var def: RoleDef = GameManager.script_role(alt.id())
	return def != null and def.team == self.team
