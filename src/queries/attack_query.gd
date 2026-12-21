class_name AttackQuery
extends Query

var target: PlayerState
var attacker: PlayerState
## Who dies instead of the target, or null. Set by the Mayor.
var redirected_to: PlayerState
var prevented := false
var reason: StringName = &""


func _init(p_target: PlayerState, p_attacker: PlayerState) -> void:
	self.target = p_target
	self.attacker = p_attacker
