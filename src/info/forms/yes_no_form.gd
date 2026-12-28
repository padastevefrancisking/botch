class_name YesNoForm
extends InfoForm

## Form for "is any of these players the <reveal>?", used by the Fortune Teller.

var reveal: Reveal
var among: Array[PlayerState]
var truth: bool

var picked: bool


func _init(p_receiver: PlayerState, p_reveal: Reveal, p_among: Array[PlayerState]) -> void:
	super(p_receiver)
	self.reveal = p_reveal
	self.among = p_among
	self.truth = self.among.any(
		func(p: PlayerState) -> bool: return self.reveal.matches(p, self.receiver)
	)

	self.pick_default()


func kind() -> StringName:
	return InfoKinds.YES_NO


func needs_storyteller() -> bool:
	return self._poisoned


func pick(p_yes: bool) -> void:
	self.picked = p_yes


func pick_default() -> void:
	pick(self.truth)


func is_true() -> bool:
	return self.picked == self.truth


func options_view() -> Dictionary:
	return {}


## An answer is true or false.
func take(answer: Variant) -> bool:
	if not answer is bool:
		return false

	pick(answer)
	return true


func to_info() -> Info:
	return YesNoInfo.new(self.receiver, self.reveal, self.among, self.picked)


func _is_on_offer() -> bool:
	return true
