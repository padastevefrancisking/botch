class_name UndertakerAbility
extends Ability

var executed: PlayerState


func gives_info() -> bool:
	return true


func act(_target: Array[PlayerState]) -> void:
	if executed == null:
		return

	var subjects: Array[PlayerState] = [self.executed]
	var form := IdentityForm.new(self.me, subjects, RevealKinds.ROLE)
	GameManager.tell(form)

	self.executed = null


func connect_signals() -> void:
	self.listen(EventBus.player_died, _on_player_died)


func _on_player_died(p_id: StringName, cause: StringName) -> void:
	if cause != DeathCauses.EXECUTION:
		return

	self.executed = GameManager.player_by_id(p_id)
