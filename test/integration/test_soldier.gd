extends GutTest
## IT-SOLDIER: the Soldier (BotC) is safe from the Demon. Seats: 0 Soldier, 1 Imp, 2 Chef.

const TEAMS := {
	Roles.SOLDIER: Teams.Kind.TOWNSFOLK,
	Roles.IMP: Teams.Kind.DEMON,
	Roles.CHEF: Teams.Kind.TOWNSFOLK,
}

var _players: Array[PlayerState]


func before_each() -> void:
	var roles: Array[RoleDef] = [
		_role(Roles.SOLDIER, SoldierAbility.new()),
		_role(Roles.IMP),
		_role(Roles.CHEF),
	]
	_players = TestFixtures.start(roles)


func after_each() -> void:
	GameManager.reset()


func _role(id: StringName, ability: Ability = null) -> RoleDef:
	return TestFixtures.role(TEAMS[id], id, ability)


func _imp_attacks(seat: int) -> void:
	GameManager.kill(_players[seat], _players[1], DeathCauses.DEMON)


func test_it_soldier_01_survives_the_demon() -> void:
	_imp_attacks(0)
	assert_true(_players[0].alive)


func test_it_soldier_02_only_the_soldier_is_safe() -> void:
	_imp_attacks(2)
	assert_false(_players[2].alive, "the Chef dies with a Soldier in play")


func test_it_soldier_03_poisoned_soldier_dies_to_the_demon() -> void:
	GameManager.add_status(_players[0], Statuses.POISONED)
	_imp_attacks(0)
	assert_false(_players[0].alive)


func test_it_soldier_04_execution_still_kills() -> void:
	GameManager.execute(_players[0])
	assert_false(_players[0].alive)


func test_it_soldier_05_other_questions_pass_through() -> void:
	# Info asks ApparentRoleQuery: the Soldier must ignore queries that aren't attacks
	assert_false(TeamReveal.new(Teams.Kind.DEMON).matches(_players[2], _players[0]))
	assert_true(TeamReveal.new(Teams.Kind.DEMON).matches(_players[1], _players[0]))
