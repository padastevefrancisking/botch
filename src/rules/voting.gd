class_name Voting
extends RefCounted


static func needed(living: int) -> int:
	return ceili(living / 2.0)


static func is_on_block(votes: int, living: int, best_so_far: int) -> bool:
	return votes >= needed(living) and votes > best_so_far
