class_name DeathContext
extends WinContext

## Someone just died. Sent by [method GameManager.kill].

var died: PlayerState
## A [DeathCauses] id.
var cause: StringName


func _init(p_died: PlayerState, p_cause: StringName) -> void:
	self.died = p_died
	self.cause = p_cause
