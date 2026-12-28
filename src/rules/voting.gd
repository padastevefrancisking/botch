class_name Voting
extends RefCounted

## The vote count needed to be executed (RULE-24, RULE-25).


## Half of the living players, rounded up.
static func needed(living: int) -> int:
	return ceili(living / 2.0)


## The vote count that puts the next nominee up for execution: enough, and more than the best so
## far.
static func to_beat(living: int, best_so_far: int) -> int:
	return maxi(needed(living), best_so_far + 1)


## Whether [param votes] puts the nominee up for execution. A tie with the best so far doesn't.
static func is_on_block(votes: int, living: int, best_so_far: int) -> bool:
	return votes >= to_beat(living, best_so_far)
