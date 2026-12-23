class_name ApparentRoleQuery
extends Query

## What does [member subject] look like to [member viewer]? Starts as their real role. The
## Recluse, Spy and red herring change it.

var subject: PlayerState
var viewer: PlayerState
var role_id: StringName
var team: Teams.Kind
var is_evil: bool


func _init(p_subject: PlayerState, p_viewer: PlayerState) -> void:
	self.subject = p_subject
	self.viewer = p_viewer
	appear_as(p_subject.role)


## Makes the subject look like [param role]: its id, team and side.
func appear_as(role: RoleDef) -> void:
	self.role_id = role.id
	self.team = role.team
	self.is_evil = Teams.is_evil(team)
