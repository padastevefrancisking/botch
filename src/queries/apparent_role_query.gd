class_name ApparentRoleQuery
extends Query

## What does [member subject] look like to [member viewer]? Starts as their real role. The
## Recluse, Spy and red herring change it.

var subject: PlayerState
var viewer: PlayerState
var role_id: StringName
var team: Teams.Kind
var is_evil: bool

var _team_locked := false


func _init(p_subject: PlayerState, p_viewer: PlayerState) -> void:
	self.subject = p_subject
	self.viewer = p_viewer
	appear_as(p_subject.role)


## Makes the subject look like [param role]: its id, team and side. The team stays the same after
## [method lock_team].
func appear_as(role: RoleDef) -> void:
	self.role_id = role.id
	self.is_evil = Teams.is_evil(role.team)
	if not self._team_locked:
		self.team = role.team


## Makes the subject look like [param p_team], whatever they register as. For the red herring:
## abilities answer in seat order, so a Recluse sitting later would otherwise replace it.
func lock_team(p_team: Teams.Kind) -> void:
	self.team = p_team
	self._team_locked = true
