class_name PoisonerAbility
extends Ability

## The Poisoner poisons one player tonight and tomorrow. The poison ends early if the Poisoner
## dies or becomes another role.

const TARGET := 1

## Who was poisoned last, or null.
var _poisoned: PlayerState


func target_count() -> int:
	return self.TARGET


func can_target(_target: PlayerState) -> bool:
	return not _target.departed


func act(_target: Array[PlayerState]) -> void:
	self._poisoned = _target[0]
	GameManager.add_status(self._poisoned, Statuses.POISONED)


func connect_signals() -> void:
	self.listen(EventBus.player_died, _on_player_died)


## Also called when the Poisoner becomes the Imp, which ends this ability. See
## [method GameManager.change_role].
func stop_listening() -> void:
	super()
	_cure()


func _on_player_died(p_id: StringName, _cause: StringName) -> void:
	# Only the Poisoner's own death matters, not their target's
	if p_id == self.me.id:
		_cure()


func _cure() -> void:
	if self._poisoned != null:
		GameManager.remove_status(self._poisoned, Statuses.POISONED)
		self._poisoned = null
