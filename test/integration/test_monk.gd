extends GutTest
## IT-MONK: the Monk (BotC) picks a player other than themselves each night; that player is safe
## from the Demon tonight. Seats: 0 Monk, 1 Imp, 2 Chef, 3 Poisoner.

const TEAMS := {
	Roles.MONK: Teams.Kind.TOWNSFOLK,
	Roles.IMP: Teams.Kind.DEMON,
	Roles.CHEF: Teams.Kind.TOWNSFOLK,
	Roles.POISONER: Teams.Kind.MINION,
}

var _players: Array[PlayerState]


func before_each() -> void:
	var roles: Array[RoleDef] = [
		TestFixtures.role(TEAMS[Roles.MONK], Roles.MONK, MonkAbility.new()),
		TestFixtures.role(TEAMS[Roles.IMP], Roles.IMP),
		TestFixtures.role(TEAMS[Roles.CHEF], Roles.CHEF),
		TestFixtures.role(TEAMS[Roles.POISONER], Roles.POISONER),
	]
	_players = TestFixtures.start(roles)
	GameManager.start_night()


func after_each() -> void:
	GameManager.reset()


func _protect(seat: int) -> void:
	_players[0].ability.act([_players[seat]] as Array[PlayerState])


func _imp_attacks(seat: int) -> void:
	GameManager.kill(_players[seat], _players[1], DeathCauses.DEMON)


func test_it_monk_01_poisoned_monk_does_not_wake() -> void:
	GameManager.add_status(_players[0], Statuses.POISONED)
	assert_false(GameManager.can_act(_players[0]), "protecting isn't information, so it fails")


func test_it_monk_02_safe_from_the_demon_but_not_from_execution() -> void:
	_protect(2)
	_imp_attacks(2)
	assert_true(_players[2].alive, "the Imp's kill fails tonight")

	GameManager.end_night()
	GameManager.execute(_players[2])
	assert_false(_players[2].alive, "the next day's execution still kills")


func test_it_monk_03_protection_ends_at_dawn() -> void:
	_protect(2)
	GameManager.end_night()
	GameManager.start_night()
	_imp_attacks(2)
	assert_false(_players[2].alive, "the Monk didn't pick them again")


func test_it_monk_04_can_pick_anyone_in_play_but_themselves() -> void:
	var monk := _players[0].ability
	_players[3].departed = true
	_players[2].alive = false
	assert_false(monk.can_target(_players[0]), "not themselves")
	assert_false(monk.can_target(_players[3]), "not someone who left")
	assert_true(monk.can_target(_players[1]), "the Imp, if they guess right")
	assert_false(monk.can_target(_players[2]), "is_in_play: a dead player can't be picked")


func test_it_monk_05_protected_imp_survives_attacking_themselves() -> void:
	_protect(1)
	_imp_attacks(1)
	assert_true(_players[1].alive, "the Imp is safe from the Demon, even themselves")


func test_it_monk_06_poison_lasts_the_day_and_ends_when_night_starts() -> void:
	GameManager.add_status(_players[2], Statuses.POISONED)
	GameManager.end_night()
	assert_true(_players[2].has_status(Statuses.POISONED), "still poisoned during the day")

	GameManager.start_night()
	assert_false(_players[2].has_status(Statuses.POISONED), "the Poisoner picks again tonight")
