class_name ApparentRoleQuery
extends Query

## What does [member subject] look like to [member viewer]? Starts as their real role. The
## Recluse, Spy and red herring change it.

var subject: PlayerState
var viewer: PlayerState
## What the viewer looks for, or null if they learn whatever it is.
var reveal: Reveal
## Who is looked at together with them: the other half of the Chef's pair. Usually null.
var beside: PlayerState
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


## Tells the Storyteller which ability is looking, and for what (RULE-63).
func to_view() -> Dictionary:
	return {
		"about": self.subject.id,
		"viewer": self.viewer.id,
		"looking_for": self.reveal.id() if self.reveal != null else &"",
		"beside": self.beside.id if self.beside != null else &"",
	}
