class_name Voting
extends RefCounted

## The vote count needed to be executed (RULE-24, RULE-25).


## Half of the living players, rounded up.
static func needed(living: int) -> int:
	return ceili(living / 2.0)


## Whether [param votes] puts the nominee up for execution. A tie with the best so far doesn't.
static func is_on_block(votes: int, living: int, best_so_far: int) -> bool:
	return votes >= needed(living) and votes > best_so_far
