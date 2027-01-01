class_name UndertakerAbility
extends Ability

## The Undertaker learns the character of whoever died by execution today. Every night but
## the first.

## Who died by execution since the Undertaker last woke, or null.
var executed: PlayerState


func gives_info() -> bool:
	return true


## They only wake when there's something to learn.
func wakes() -> bool:
	return super() and self.executed != null


func act(_target: Array[PlayerState]) -> void:
	if executed == null:
		return

	var subjects: Array[PlayerState] = [self.executed]
	var form := IdentityForm.new(self.me, subjects, RevealKinds.ROLE)
	GameManager.tell(form)

	self.executed = null


func connect_signals() -> void:
	self.listen(EventBus.player_died, _on_player_died)
	self.listen(EventBus.phase_changed, _on_phase_changed)


## Listens for the death, not the execution, because an execution that kills nobody teaches nothing.
func _on_player_died(p_id: StringName, cause: StringName) -> void:
	if cause != DeathCauses.EXECUTION:
		return

	self.executed = GameManager.player_by_id(p_id)


func _on_phase_changed(phase: StringName) -> void:
	if phase == Phases.DAWN:
		self.executed = null
