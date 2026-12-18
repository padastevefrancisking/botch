class_name AttackQuery
extends Query

var target: PlayerState
var attacker: PlayerState
var prevented := false
var reason: StringName = &""


func _init(p_target: PlayerState, p_attacker: PlayerState) -> void:
	self.target = p_target
	self.attacker = p_attacker
