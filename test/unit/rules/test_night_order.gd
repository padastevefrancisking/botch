extends GutTest
## UT-NIGHT: who wakes, and in what order (rules.md §8, requirements.md ST-06).
## The order is defined per role, so these tests use real role ids.


func _role(id: StringName, team: Teams.Kind, ability: Ability = null) -> RoleDef:
	return TestFixtures.role(team, id, ability)


func _seat_all(roles: Array[RoleDef]) -> Array[PlayerState]:
	var out: Array[PlayerState] = []
	for seat in roles.size():
		out.append(TestFixtures.player_with(seat, roles[seat]))
	return out


func _woken_roles(players: Array[PlayerState], first_night: bool) -> Array:
	return NightOrder.wake_list(players, first_night).map(
		func(p: PlayerState) -> StringName: return p.shown_role.id
	)


func test_ut_night_01_s8_wakes_in_night_order_not_seat_order() -> void:
	var roles: Array[RoleDef] = [
		_role(Roles.BUTLER, Teams.Kind.OUTSIDER),
		_role(Roles.LIBRARIAN, Teams.Kind.TOWNSFOLK),
		_role(Roles.POISONER, Teams.Kind.MINION),
	]
	assert_eq(_woken_roles(_seat_all(roles), true), [Roles.POISONER, Roles.LIBRARIAN, Roles.BUTLER])


func test_ut_night_02_st_06_skips_dead_departed_and_absent_roles() -> void:
	var roles: Array[RoleDef] = [
		_role(Roles.POISONER, Teams.Kind.MINION),
		_role(Roles.LIBRARIAN, Teams.Kind.TOWNSFOLK),
		_role(Roles.EMPATH, Teams.Kind.TOWNSFOLK),
		_role(Roles.SOLDIER, Teams.Kind.TOWNSFOLK),
	]
	var players := _seat_all(roles)
	players[0].alive = false
	players[1].departed = true
	# Soldier never wakes; Poisoner is dead, Librarian departed.
	assert_eq(_woken_roles(players, true), [Roles.EMPATH])


func test_ut_night_03_rule_08_wakes_at_the_shown_role() -> void:
	var drunk := TestFixtures.player_with(
		1, _role(Roles.DRUNK, Teams.Kind.OUTSIDER), _role(Roles.LIBRARIAN, Teams.Kind.TOWNSFOLK)
	)
	var players: Array[PlayerState] = [
		TestFixtures.player_with(0, _role(Roles.CHEF, Teams.Kind.TOWNSFOLK)),
		drunk,
		TestFixtures.player_with(2, _role(Roles.WASHERWOMAN, Teams.Kind.TOWNSFOLK)),
	]
	assert_eq(NightOrder.wake_list(players, true), [players[2], drunk, players[0]])


func test_ut_night_04_s8_first_night_and_other_nights_differ() -> void:
	var roles: Array[RoleDef] = [
		_role(Roles.MONK, Teams.Kind.TOWNSFOLK),
		_role(Roles.LIBRARIAN, Teams.Kind.TOWNSFOLK),
	]
	var players := _seat_all(roles)
	assert_eq(_woken_roles(players, true), [Roles.LIBRARIAN], "first night")
	assert_eq(_woken_roles(players, false), [Roles.MONK], "other nights")


func test_ut_night_05_s8_dead_player_wakes_if_ability_works_when_dead() -> void:
	var raven := _role(Roles.RAVENKEEPER, Teams.Kind.TOWNSFOLK, TestFixtures.WorksWhenDead.new())
	var roles: Array[RoleDef] = [raven]
	var players := _seat_all(roles)
	players[0].alive = false
	assert_eq(_woken_roles(players, false), [Roles.RAVENKEEPER])


func test_ut_night_06_s8_order_between_roles_that_affect_each_other() -> void:
	# Poison and protection come before the attack, and the Empath reads who is left after it
	var roles: Array[RoleDef] = [
		_role(Roles.EMPATH, Teams.Kind.TOWNSFOLK),
		_role(Roles.IMP, Teams.Kind.DEMON),
		_role(Roles.MONK, Teams.Kind.TOWNSFOLK),
		_role(Roles.POISONER, Teams.Kind.MINION),
	]
	assert_eq(
		_woken_roles(_seat_all(roles), false), [Roles.POISONER, Roles.MONK, Roles.IMP, Roles.EMPATH]
	)


func test_ut_night_07_new_imp_wakes_instead_of_the_dead_one() -> void:
	var imp := _role(Roles.IMP, Teams.Kind.DEMON)
	var players: Array[PlayerState] = [
		TestFixtures.player_with(0, imp), TestFixtures.player_with(1, imp)
	]
	players[0].alive = false
	assert_eq(NightOrder.wake_list(players, false), [players[1]])
