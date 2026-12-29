class_name PlayerState
extends RefCounted

## One player: who they are, their role, and what has happened to them.

var id: StringName
var display_name: String
var seat_no: int

var role: RoleDef
## The role they were given, which is shown after the game (ST-15). [member role] can change.
var starting_role: RoleDef
## The role they think they have. Different from [member role] only for the Drunk.
var shown_role: RoleDef
var ability: Ability

var alive := true
## Whether they still have the one vote they get after dying (RULE-23).
var has_ghost_vote := true
## Whether they left the game. They may still be [member alive], see [method is_in_play].
var departed := false
var statuses: Dictionary[StringName, bool] = {}


func _init(p_id: StringName, p_name: String, p_seat: int, p_role: RoleDef) -> void:
	self.id = p_id
	self.display_name = p_name
	self.seat_no = p_seat
	self.role = p_role
	self.starting_role = p_role
	self.shown_role = p_role


func has_status(status: StringName) -> bool:
	return self.statuses.get(status, false)


func is_in_play() -> bool:
	return self.alive and not self.departed


## Their real side. What they register as may differ, see [ApparentRoleQuery].
func is_evil() -> bool:
	return Teams.is_evil(self.role.team)


static func ids(players: Array[PlayerState]) -> Array[StringName]:
	var out: Array[StringName] = []
	for p in players:
		out.append(p.id)
	return out
