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


## An [InfoKinds] id: what this form usually leads to, so the screen knows how to ask it. "None in
## play" is still [constant InfoKinds.ONE_OF].
@abstract func kind() -> StringName


## Whether the Storyteller may pick something that isn't true.
func may_be_false() -> bool:
	return _poisoned


## Whether the Storyteller has to see it before the receiver does, even with nothing to choose.
func needs_confirming() -> bool:
	return true


## Whether there is anything for the Storyteller to choose.
@abstract func needs_storyteller() -> bool

## Picks a true answer, or the first one on offer if nothing is true.
@abstract func pick_default() -> void

## Whether the current answer is the truth.
@abstract func is_true() -> bool

## What may be picked, as ids and numbers for the Storyteller's screen.
@abstract func options_view() -> Dictionary

## Picks what the Storyteller sent, which can be anything. Returns false if it makes no sense.
## Whether it's allowed is up to [method is_valid].
@abstract func take(answer: Variant) -> bool

## The current answer as a message.
@abstract func to_info() -> Info

## Whether the current answer is complete and made of things that may be picked.
@abstract func _is_on_offer() -> bool
