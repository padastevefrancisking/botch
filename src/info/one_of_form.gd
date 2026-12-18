class_name OneOfForm
extends InfoForm

## Form for "one of these players is the ___" about roles on [member team].
## A healthy receiver must be told the truth. A hexed one may be told any role on the team and
## any players, the truth included.

var team: Teams.Kind
## Role ids that may be picked.
var roles: Array[StringName] = []
## Players that may be shown.
var players: Array[PlayerState] = []
## How many players to pick.
var shown: int
## Whether "none of them are in play" may be picked.
var can_say_none: bool
## Who really registers on [member team], and as which role. Shows the Storyteller what's true.
var matches: Dictionary[PlayerState, StringName] = {}

var picked_role: StringName = &""
var picked_players: Array[PlayerState] = []
var picked_none := false

var _hexed: bool


func _init(
	p_receiver: PlayerState, p_team: Teams.Kind, p_shown: int, p_none_allowed := false
) -> void:
	self.receiver = p_receiver
	self.team = p_team
	self._hexed = p_receiver.has_status(Statuses.POISONED)

	# Anyone but the receiver can be shown
	self.players = GameManager.players.filter(func(p: PlayerState) -> bool: return p != p_receiver)
	self.shown = mini(p_shown, players.size())

	# Find the true answers, then the false ones if the receiver is hexed
	_find_matches()
	if _hexed:
		_add_script_roles()

	self.can_say_none = matches.is_empty() or (_hexed and p_none_allowed)
	pick_default()


func pick(p_role_id: StringName, p_players: Array[PlayerState]) -> void:
	self.picked_role = p_role_id
	self.picked_players = p_players.duplicate()
	self.picked_none = false


func pick_none() -> void:
	self.picked_role = &""
	self.picked_players = []
	self.picked_none = true


## The first real match, shown with the first other players.
func pick_default() -> void:
	if matches.is_empty():
		pick_none()
		return

	var subject: PlayerState = matches.keys()[0]
	var others := players.filter(func(p: PlayerState) -> bool: return p != subject)
	var chosen: Array[PlayerState] = [subject]
	chosen.append_array(others.slice(0, shown - 1))
	pick(matches[subject], chosen)


func needs_storyteller() -> bool:
	# With enough players to choose from, every role can be shown in more than one way
	var ways := 2 if players.size() > shown else 1
	var answers := roles.size() * ways + (1 if can_say_none else 0)
	return answers > 1


func is_valid() -> bool:
	if picked_none:
		return can_say_none

	# The role must be on offer, with the right number of different players
	if not roles.has(picked_role) or picked_players.size() != shown:
		return false
	for p in picked_players:
		if not players.has(p) or picked_players.count(p) > 1:
			return false

	# Only a hexed receiver may be told something false
	return _hexed or is_true()


## Whether the current answer is the truth.
func is_true() -> bool:
	if picked_none:
		return matches.is_empty()
	return picked_players.any(
		func(p: PlayerState) -> bool: return matches.has(p) and matches[p] == picked_role
	)


func to_info() -> Info:
	if picked_none:
		return CountInfo.new(receiver, TeamReveal.new(team), 0, [] as Array[PlayerState])

	# Seat order, so the order doesn't give away who the match is
	var among := picked_players.duplicate()
	among.sort_custom(func(a: PlayerState, b: PlayerState) -> bool: return a.seat_no < b.seat_no)
	return OneOfInfo.new(receiver, RoleReveal.new(picked_role), among, team)


func _find_matches() -> void:
	for p in players:
		var seen := GameManager.ask(ApparentRoleQuery.new(p, receiver)) as ApparentRoleQuery
		# No role appears twice (RULE-04), so the receiver's own role would give the lie away
		if seen.team != team or seen.role_id == receiver.shown_role.id:
			continue
		matches[p] = seen.role_id
		_offer(seen.role_id)


func _add_script_roles() -> void:
	for role in GameManager.script_roles:
		if role.team == team and role.id != receiver.shown_role.id:
			_offer(role.id)


func _offer(role_id: StringName) -> void:
	if not roles.has(role_id):
		roles.append(role_id)
