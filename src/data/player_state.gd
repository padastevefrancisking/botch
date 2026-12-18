class_name PlayerState
extends RefCounted

var id: StringName
var display_name: String
var seat_no: int
var peer_id: int

var role: RoleDef
var shown_role: RoleDef
var ability: Ability

var alive := true
var has_ghost_vote := true
var departed := false
var statuses: Dictionary[StringName, bool] = {}


func _init(p_id: StringName, p_name: String, p_seat: int, p_role: RoleDef, p_peer_id := 0) -> void:
	self.id = p_id
	self.display_name = p_name
	self.seat_no = p_seat
	self.role = p_role
	self.shown_role = p_role
	self.peer_id = p_peer_id


func has_status(status: StringName) -> bool:
	return self.statuses.get(status, false)


func is_in_play() -> bool:
	return self.alive and not self.departed


func is_evil() -> bool:
	return Teams.is_evil(self.role.team)
