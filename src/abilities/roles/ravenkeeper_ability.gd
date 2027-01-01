class_name RavenkeeperAbility
extends Ability

## The Ravenkeeper wakes on the night they die, picks a player and learns their character.

const TARGET := 1

## True from their death at night until they use the ability.
var _died_tonight := false


func target_count() -> int:
	return self.TARGET


func can_target(_target: PlayerState) -> bool:
	return not _target.departed


func gives_info() -> bool:
	return true


func wakes() -> bool:
	return self._died_tonight


func act(_target: Array[PlayerState]) -> void:
	# Only on the night they die, and only once
	if not self._died_tonight:
		return

	var form := IdentityForm.new(self.me, _target, RevealKinds.ROLE)
	GameManager.tell(form)
	self._died_tonight = false


func connect_signals() -> void:
	self.listen(EventBus.player_died, _on_player_died)
	self.listen(EventBus.phase_changed, _on_phase_changed)


func _on_player_died(p_id: StringName, _cause: StringName) -> void:
	if p_id == self.me.id and Phases.is_night(GameManager.phase):
		self._died_tonight = true


func _on_phase_changed(phase: StringName) -> void:
	if phase == Phases.DAWN:
		self._died_tonight = false
