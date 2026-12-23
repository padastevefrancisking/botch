class_name MonkAbility
extends Ability

## The Monk picks another player each night, except the first. The Demon can't kill them tonight.

const TARGET := 1


func target_count() -> int:
	return self.TARGET


func can_target(_target: PlayerState) -> bool:
	return not _target.departed and _target != self.me


func act(_target: Array[PlayerState]) -> void:
	var subject := _target[0]
	GameManager.add_status(subject, Statuses.PROTECTED)
