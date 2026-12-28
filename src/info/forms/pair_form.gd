class_name PairForm
extends InfoForm

## Form for "there are N pairs of <reveal> neighbours", used by the Chef.

var reveal: Reveal
## The most that can be said: every pair of neighbours matching.
var highest: int

var picked: int
var truth := 0


func _init(p_receiver: PlayerState, p_reveal: Reveal) -> void:
	super(p_receiver)
	self.reveal = p_reveal

	var pairs := Seating.neighbour_pairs(GameManager.players)
	self.highest = pairs.size()

	# Ask again for each pair: a Recluse between two evil players may look evil in only one
	for pair in pairs:
		var first: PlayerState = pair[0]
		var second: PlayerState = pair[1]
		if (
			self.reveal.matches(first, self.receiver, second)
			and self.reveal.matches(second, self.receiver, first)
		):
			self.truth += 1

	self.pick_default()


func kind() -> StringName:
	return InfoKinds.PAIR


func needs_storyteller() -> bool:
	return _poisoned


func pick(p_count: int) -> void:
	self.picked = p_count


func pick_default() -> void:
	pick(self.truth)


func is_true() -> bool:
	return self.picked == self.truth


func options_view() -> Dictionary:
	return {"highest": self.highest}


## An answer is a number.
func take(answer: Variant) -> bool:
	if not answer is int:
		return false

	pick(answer)
	return true


func to_info() -> Info:
	return PairInfo.new(self.receiver, self.reveal, self.picked)


func _is_on_offer() -> bool:
	return picked >= 0 and picked <= highest
