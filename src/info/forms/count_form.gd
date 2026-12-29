class_name CountForm
extends InfoForm

## Form for "N of these players are <reveal>", used by the Empath.

var reveal: Reveal
## Who is counted. Empty means everyone in play.
var among: Array[PlayerState]
var truth := 0
## The most that can be said: the number of players counted.
var highest: int

var picked: int


func _init(p_receiver: PlayerState, p_reveal: Reveal, p_among: Array[PlayerState] = []) -> void:
	super(p_receiver)
	self.reveal = p_reveal
	self.among = p_among

	var counted := among
	if counted.is_empty():
		counted = GameManager.players.filter(func(p: PlayerState) -> bool: return p.is_in_play())
	self.highest = counted.size()
	for p in counted:
		if reveal.matches(p, self.receiver):
			self.truth += 1

	pick_default()


func pick(p_count: int) -> void:
	self.picked = p_count


func pick_default() -> void:
	self.pick(self.truth)


func kind() -> StringName:
	return InfoKinds.COUNT


func needs_storyteller() -> bool:
	return self._poisoned and self.highest > 0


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
	return CountInfo.new(self.receiver, self.reveal, self.picked, self.among)


func _is_on_offer() -> bool:
	return self.picked >= 0 and self.picked <= self.highest
