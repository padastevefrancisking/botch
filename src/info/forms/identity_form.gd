class_name IdentityForm
extends InfoForm

var truths: Dictionary[PlayerState, Reveal] = {}

var picked_subject: PlayerState
var picked: Reveal


func _init(
	p_receiver: PlayerState, p_subjects: Array[PlayerState], reveal_kind: StringName
) -> void:
	super(p_receiver)
	for p in p_subjects:
		self.truths[p] = Reveal.of(reveal_kind, p, p_receiver)
	pick_default()


func reveals_for(p_subject: PlayerState) -> Array[Reveal]:
	var out: Array[Reveal] = [self.truths[p_subject]]
	if self._poisoned:
		out.append_array(self.truths[p_subject].alternatives())
	return out


func pick(p_subject: PlayerState, p_reveal: Reveal) -> void:
	self.picked_subject = p_subject
	self.picked = p_reveal


func pick_default() -> void:
	if not self.truths.is_empty():
		var first: PlayerState = self.truths.keys().get(0)
		pick(first, self.truths[first])


func needs_storyteller() -> bool:
	return self._poisoned or self.truths.size() > 1


func is_true() -> bool:
	return self.truths[self.picked_subject].equals(self.picked)


func to_info() -> Info:
	return IdentityInfo.new(self.receiver, self.picked, self.picked_subject)


func _is_on_offer() -> bool:
	if self.picked == null or not self.truths.has(self.picked_subject):
		return false

	var reveals := reveals_for(self.picked_subject)
	return self.picked.is_in(reveals)
