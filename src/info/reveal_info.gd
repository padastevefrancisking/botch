@abstract class_name RevealInfo
extends Info

## A message about one [Reveal], such as "is the Imp" or "are evil". Most info is this kind.

var reveal: Reveal


func _init(p_receiver: PlayerState, p_reveal: Reveal) -> void:
	super(p_receiver)
	self.reveal = p_reveal


func to_view() -> Dictionary:
	var view := super()
	view["reveal_kind"] = self.reveal.kind()
	view["reveal_id"] = self.reveal.id()
	return view
