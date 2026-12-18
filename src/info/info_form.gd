@abstract class_name InfoForm
extends RefCounted

## What the Storyteller fills in, once, when they have to put the true answer together themselves.
## Data only: a UI reads what may be picked and records the picks. Starts on a valid, true answer.

var receiver: PlayerState

## False when only one answer is possible, so there is nothing to ask.
@abstract func needs_storyteller() -> bool

## Picks a valid, true answer.
@abstract func pick_default() -> void

## Whether the current answer may be told to [member receiver].
@abstract func is_valid() -> bool

@abstract func to_info() -> Info
