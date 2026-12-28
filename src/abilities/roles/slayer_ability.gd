class_name SlayerAbility
extends Ability

## Once per game, by day, the Slayer picks a player. If they are the Demon, they die.

const TARGET := 1

var _used := false


func target_count() -> int:
	return self.TARGET


func can_target(_target: PlayerState) -> bool:
	return not _target.departed


func acts_by_day() -> bool:
	return true


func act(_target: Array[PlayerState]) -> void:
	if not Phases.is_day(GameManager.phase) or _used:
		return

	# The shot is spent even if they're poisoned
	self._used = true
	if not GameManager.is_working(self.me):
		return

	# What the target registers as matters, so a Recluse can die
	var subject := _target[0]
	var demon := TeamReveal.new(Teams.Kind.DEMON)
	if demon.matches(subject, self.me):
		GameManager.kill(subject, self.me, DeathCauses.SLAYER)
