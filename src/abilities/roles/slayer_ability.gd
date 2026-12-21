class_name SlayerAbility
extends Ability

const TARGET := 1
var _used := false


func target_count() -> int:
	return self.TARGET


func can_target(_target: PlayerState) -> bool:
	return _target.is_in_play()


func act(_target: Array[PlayerState]) -> void:
	if not Phases.is_day(GameManager.phase) or _used:
		return

	self._used = true
	if not GameManager.is_working(self.me):
		return

	var subject := _target[0]
	var demon := TeamReveal.new(Teams.Kind.DEMON)
	if demon.matches(subject, self.me):
		GameManager.kill(subject, self.me, DeathCauses.SLAYER)
