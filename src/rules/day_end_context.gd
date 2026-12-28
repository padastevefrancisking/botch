class_name DayEndContext
extends WinContext

## The day just ended, after any execution.

## Whether anyone was executed today, even if they didn't die.
var executed_today: bool


func _init(p_executed_today: bool) -> void:
	self.executed_today = p_executed_today
