class_name ButlerAbility
extends Ability

## The Butler picks a Master each night, and may only vote the next day if their Master does.
## The game marks the Master but doesn't block the vote: as in BotC, that's up to the Butler.

const TARGET := 1


func target_count() -> int:
	return self.TARGET


func can_target(_target: PlayerState) -> bool:
	return not _target.departed and _target != self.me


func act(_target: Array[PlayerState]) -> void:
	var subject: PlayerState = _target[0]
	GameManager.add_status(subject, Statuses.MASTER)
