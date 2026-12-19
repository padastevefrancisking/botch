class_name CountForm
extends InfoForm


var reveal: Reveal
var among: Array[PlayerState]
var truth := 0
var highest: int

var picked: int

func _init(
	p_receiver: PlayerState,
	p_reveal: Reveal,
	p_among: Array[PlayerState]
) -> void:
	super(p_receiver)
	self.reveal = p_reveal
	self.among = p_among

	var counted := among
	if counted.is_empty():
		counted = GameManager.players.filter(
			func(p: PlayerState) -> bool: return p.is_in_play()
		)
	self.highest = counted.size()
	for p in counted:
		if reveal.matches(p, self.receiver):
			self.truth += 1

	pick_default()

func pick(p_count: int) -> void:
	self.picked = self.p_count

func pick_default() -> void:
	self.pick(self.truth)

func needs_storyteller() -> bool:
	return self._hexed and self.highest > 0

func is_true() -> bool:
	return self.picked == self.truth

func to_info() -> Info:
	return CountInfo.new(
		self.receiver,
		self.reveal,
		self.picked,
		self.among
	)

func _is_on_offer() -> bool:
	return self.picked >= 0 and self.picked <= self.highest
