class_name TestFixtures
extends RefCounted
## Builders for role-agnostic test data. No `test_` prefix, so GUT does not run it.
##
## The inner abilities copy the pattern of a documented role without being that role, so tests
## stay valid while the role list is still changing (test-cases.md O-3).


## Sentinel pattern (rules.md §7): a Fiend attack on the owner is prevented.
class PreventAttack:
	extends Ability

	func modify(query: Query) -> void:
		var attack := query as AttackQuery
		if attack != null and attack.target == me:
			attack.prevented = true


## Mimic / Lookalike pattern (rules.md §7): the owner registers as [member as_role].
## Exported so [method Resource.duplicate] copies it to each player's ability.
## Keeps working after death, like the BotC Recluse and Spy ("even if dead").
class RegisterAs:
	extends Ability

	@export var as_role: RoleDef

	func works_when_dead() -> bool:
		return true

	func modify(query: Query) -> void:
		var seen := query as ApparentRoleQuery
		if seen != null and seen.subject == me:
			seen.appear_as(as_role)


## An ability that wakes its owner after death, like a Ravenkeeper who died tonight.
class WakesWhenDead:
	extends Ability

	func wakes_when_dead() -> bool:
		return true


## Any information ability (hexed means it still acts, but may learn false info).
class GivesInfo:
	extends Ability

	func gives_info() -> bool:
		return true


## An ability that keeps working after death (rules.md §7, "unless the ability says otherwise"),
## but doesn't wake its owner.
class WorksWhenDead:
	extends Ability

	func works_when_dead() -> bool:
		return true


## Signal pattern (roster-draft §1): counts [signal EventBus.player_died].
class DeathListener:
	extends Ability

	var heard := 0

	func connect_signals() -> void:
		listen(EventBus.player_died, _on_player_died)

	func _on_player_died(_player_id: StringName, _cause: StringName) -> void:
		heard += 1


## A role on [param team]. Without an id, one is made from the team. Without an ability,
## it gets a plain [Ability], because [method GameManager.add_player] copies it.
static func role(team: Teams.Kind, id: StringName = &"", ability: Ability = null) -> RoleDef:
	var rid := id
	if rid == &"":
		rid = StringName("ROLE_TEST_" + String(Teams.Kind.find_key(team)))
	return RoleDef.new(rid, String(rid), team, ability if ability != null else Ability.new())


## A [RegisterAs] ability that makes its owner register as [param as_role].
static func register_as(as_role: RoleDef) -> Ability:
	var ability := RegisterAs.new()
	ability.as_role = as_role
	return ability


## A player in [param seat] with a unique role on [param team]. Id is "p<seat>". For pure
## unit tests: the ability is the role's own (not copied), and nothing is added to GameManager.
static func player(
	seat: int, team: Teams.Kind = Teams.Kind.TOWNSFOLK, shown: RoleDef = null
) -> PlayerState:
	return player_with(seat, role(team, StringName("ROLE_TEST_%d" % seat)), shown)


## A player in [param seat] with [param real] as their role.
static func player_with(seat: int, real: RoleDef, shown: RoleDef = null) -> PlayerState:
	var p := PlayerState.new(StringName("p%d" % seat), "Player %d" % seat, seat, real)
	if shown != null:
		p.shown_role = shown
	p.ability = real.ability
	p.ability.me = p
	return p


## One player per entry of [param teams]; the index is the seat number.
static func players(teams: Array) -> Array[PlayerState]:
	var out: Array[PlayerState] = []
	for seat in teams.size():
		out.append(player(seat, teams[seat]))
	return out


## [param count] Townsfolk.
static func town(count: int) -> Array[PlayerState]:
	var teams := []
	teams.resize(count)
	teams.fill(Teams.Kind.TOWNSFOLK)
	return players(teams)


## Starts a GameManager game with [param roles] in seat order (the script is the same roles).
static func start(roles: Array[RoleDef]) -> Array[PlayerState]:
	GameManager.setup(roles, roles)
	return GameManager.players


## One unique role per entry of [param teams], for [method start].
static func roles(teams: Array) -> Array[RoleDef]:
	var out: Array[RoleDef] = []
	for i in teams.size():
		out.append(role(teams[i], StringName("ROLE_TEST_%d" % i)))
	return out


## Sorted seat numbers of [param players], for order-free comparisons.
static func seats(list: Array) -> Array:
	var out := []
	for p in list:
		out.append(p.seat_no)
	out.sort()
	return out
