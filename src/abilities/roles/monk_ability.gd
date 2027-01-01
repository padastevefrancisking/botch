class_name MonkAbility
extends Ability

## The Monk picks another player each night, except the first. The Demon can't kill them tonight.

const TARGET := 1

var protected: PlayerState


func target_count() -> int:
	return self.TARGET


func can_target(_target: PlayerState) -> bool:
	return not _target.departed and _target != self.me


func act(_target: Array[PlayerState]) -> void:
	self.protected = _target[0]
	GameManager.add_status(self.protected, Statuses.PROTECTED)


func stop_listening() -> void:
	super()
	if self.protected != null:
		GameManager.remove_status(self.protected, Statuses.PROTECTED)
