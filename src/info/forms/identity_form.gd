class_name IdentityForm
extends InfoForm

## Form for "this player is the <reveal>", used by the Undertaker and Ravenkeeper.

## Who may be named, with what each one looks like to the receiver. Asked once, so it can't change.
var truths: Dictionary[PlayerState, Reveal] = {}

var picked_subject: PlayerState
var picked: Reveal


func _init(
	p_receiver: PlayerState, p_subjects: Array[PlayerState], reveal_kind: StringName
) -> void:
	super(p_receiver)
	for p in p_subjects:
		self.truths[p] = (
			RoleReveal.new(p.shown_role.id)
			if _is_deceived_about(p)
			else Reveal.of(reveal_kind, p, p_receiver)
		)
	pick_default()


## What may be said about [param p_subject]: the truth first, then any false reveal if poisoned. The
## Drunk only ever learns about themself what they already believe.
func reveals_for(p_subject: PlayerState) -> Array[Reveal]:
	var out: Array[Reveal] = [self.truths[p_subject]]
	if not self._poisoned or _is_deceived_about(p_subject):
		return out

	# Never the receiver's own role as a lie: only one player has each role, so it would give the
	# poison away. Their shown role, since that's the one they believe they have
	var own := RoleReveal.new(self.receiver.shown_role.id)
	for reveal in self.truths[p_subject].alternatives():
		if not reveal.equals(own):
			out.append(reveal)
	return out


func pick(p_subject: PlayerState, p_reveal: Reveal) -> void:
	self.picked_subject = p_subject
	self.picked = p_reveal


func pick_default() -> void:
	if not self.truths.is_empty():
		var first: PlayerState = self.truths.keys().get(0)
		pick(first, self.truths[first])


func kind() -> StringName:
	return InfoKinds.IDENTITY


## There is nothing to choose for a Drunk who picked themself.
func may_be_false() -> bool:
	return super() and not _is_deceived_about(self.picked_subject)


func needs_storyteller() -> bool:
	return self._poisoned or self.truths.size() > 1


func is_true() -> bool:
	return self.truths[self.picked_subject].equals(self.picked)


## By player: the truth first, then what else may be said about them.
func options_view() -> Dictionary:
	var out := {}
	for p in self.truths:
		out[p.id] = reveals_for(p).map(func(r: Reveal) -> StringName: return r.id())
	return {"reveals": out}


## An answer has "player" and "reveal", both ids.
func take(answer: Variant) -> bool:
	if not answer is Dictionary:
		return false

	var subject := Answers.player(answer, "player")
	if not self.truths.has(subject):
		return false

	pick(subject, Answers.reveal(answer, "reveal", reveals_for(subject)))
	return self.picked != null


func to_info() -> Info:
	return IdentityInfo.new(self.receiver, self.picked, self.picked_subject)


## Whether this is the Drunk asking about themself. They must never find out (RULE-08).
func _is_deceived_about(subject: PlayerState) -> bool:
	return subject == self.receiver and subject.role.id != subject.shown_role.id


func _is_on_offer() -> bool:
	if self.picked == null or not self.truths.has(self.picked_subject):
		return false

	var reveals := reveals_for(self.picked_subject)
	return self.picked.is_in(reveals)
