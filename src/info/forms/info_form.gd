@abstract class_name InfoForm
extends RefCounted
## Decides the answer for one Info: what is true, what may be picked, and what was picked.

var receiver: PlayerState
var _poisoned: bool


func _init(p_receiver: PlayerState) -> void:
	self.receiver = p_receiver
	_poisoned = (p_receiver.has_status(Statuses.POISONED) or p_receiver.ability.may_learn_false())


func is_valid() -> bool:
	return _is_on_offer() and (_poisoned or is_true())


## Whether there is anything for the Storyteller to choose.
@abstract func needs_storyteller() -> bool

## Picks a true answer, or the first one on offer if nothing is true.
@abstract func pick_default() -> void

## Whether the current answer is the truth.
@abstract func is_true() -> bool

## The current answer as a message.
@abstract func to_info() -> Info

## Whether the current answer is complete and made of things that may be picked.
@abstract func _is_on_offer() -> bool
