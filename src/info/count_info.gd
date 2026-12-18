class_name CountInfo
extends Info
## "N of these players are <reveal>". An empty [member among] means everyone in play.

var count: int
var among: Array[PlayerState]


func _init(
	p_receiver: PlayerState, p_reveal: Reveal, p_count: int, p_among: Array[PlayerState]
) -> void:
	self.receiver = p_receiver
	self.reveal = p_reveal
	self.count = p_count
	self.among = p_among


func kind() -> StringName:
	return InfoKinds.COUNT


func false_versions() -> Array[Info]:
	var out: Array[Info] = []
	for i in _pool(self.among).size() + 1:
		if i != count:
			out.append(CountInfo.new(self.receiver, self.reveal, i, self.among))
	return out


func to_view() -> Dictionary:
	return {
		"kind": self.kind(),
		"receiver": self.receiver.id,
		"reveal_kind": self.reveal.kind(),
		"reveal_id": self.reveal.id(),
		"count": self.count,
		"among": self.among.map(func(p: PlayerState) -> StringName: return p.id)
	}


## The true info: counts who in [param p_among] looks like [param p_reveal] to the receiver.
static func measure(
	p_receiver: PlayerState, p_reveal: Reveal, p_among: Array[PlayerState] = []
) -> CountInfo:
	var n := 0
	for p in _pool(p_among):
		if p_reveal.matches(p, p_receiver):
			n += 1
	return CountInfo.new(p_receiver, p_reveal, n, p_among)


static func _pool(p_among: Array[PlayerState]) -> Array[PlayerState]:
	if not p_among.is_empty():
		return p_among

	return GameManager.players.filter(func(p: PlayerState) -> bool: return p.is_in_play())
