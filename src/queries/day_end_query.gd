class_name DayEndQuery
extends Query

var execution_occured: bool
var winner: StringName = Winners.NONE


func _init(p_execution: bool) -> void:
	self.execution_occured = p_execution
