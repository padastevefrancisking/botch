@abstract class_name Question
extends RefCounted

## Something the Storyteller has to decide or confirm. Starts on a default answer.

## What the Storyteller's screen needs to ask it: ids, numbers and the default answer.
@abstract func to_view() -> Dictionary

## Changes the answer. Returns false, and goes back to the default, if it isn't allowed. The answer
## comes from another computer, so it can be anything.
@abstract func take(answer: Variant) -> bool
