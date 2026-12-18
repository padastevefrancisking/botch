extends GutTest
## IT-ACT: who wakes to use their ability (rules.md glossary "Hexed", §7, §8).


func after_each() -> void:
	GameManager.reset()


func _start(abilities: Array[Ability]) -> Array[PlayerState]:
	var roles: Array[RoleDef] = []
	for i in abilities.size():
		roles.append(
			TestFixtures.role(Teams.Kind.TOWNSFOLK, StringName("ROLE_TEST_%d" % i), abilities[i])
		)
	return TestFixtures.start(roles)


func test_it_act_01_hexed_info_role_still_acts_other_hexed_roles_do_not() -> void:
	var abilities: Array[Ability] = [TestFixtures.GivesInfo.new(), Ability.new()]
	var players := _start(abilities)
	for p in players:
		GameManager.add_status(p, Statuses.POISONED)

	assert_true(GameManager.can_act(players[0]), "info may be false, but they still wake")
	assert_false(GameManager.can_act(players[1]), "their ability fails")
	for p in players:
		assert_false(GameManager.is_working(p), "neither affects queries while hexed")


func test_it_act_02_s8_dead_players_act_only_if_their_ability_works_when_dead() -> void:
	var abilities: Array[Ability] = [
		Ability.new(), TestFixtures.WorksWhenDead.new(), TestFixtures.WorksWhenDead.new()
	]
	var players := _start(abilities)
	players[0].alive = false
	players[1].alive = false
	players[2].departed = true

	assert_false(GameManager.can_act(players[0]), "dead")
	assert_true(GameManager.can_act(players[1]), "dead, but works when dead")
	assert_false(GameManager.can_act(players[2]), "departed players never act")
