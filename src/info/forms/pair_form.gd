class_name PairForm
extends InfoForm

## Form for "there are N pairs of <reveal> neighbours", used by the Chef.

var reveal: Reveal
## The most pairs that can be said: everyone in play matching.
var highest: int

var picked: int
var truth: int


func _init(p_receiver: PlayerState, p_reveal: Reveal) -> void:
	super(p_receiver)
	self.reveal = p_reveal

	var ring := GameManager.players.filter(func(p: PlayerState) -> bool: return p.is_in_play())
	var size := ring.size()
	# Two players make one pair, not two
	self.highest = size if size > 2 else size - 1

	var matching := ring.filter(
		func(p: PlayerState) -> bool: return self.reveal.matches(p, self.receiver)
	)
	self.truth = Seating.count_pairs(ring, matching)

	self.pick_default()


func needs_storyteller() -> bool:
	return _poisoned


func pick(p_count: int) -> void:
	self.picked = p_count


func pick_default() -> void:
	pick(self.truth)


func is_true() -> bool:
	return self.picked == self.truth


func to_info() -> Info:
	return PairInfo.new(self.receiver, self.reveal, self.picked)


func _is_on_offer() -> bool:
	return picked >= 0 and picked <= highest
