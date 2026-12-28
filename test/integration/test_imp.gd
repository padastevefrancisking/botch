extends GutTest
## IT-IMP: the Imp (BotC) kills a player each night. If they kill themselves, a Minion becomes the
## Imp. The Scarlet Woman has her own tests (IT-SCARLET).
## Seats: 0 Imp, 1 Mayor, 2 Chef, 3 Soldier, 4 Poisoner, 5 Spy, 6 Empath.

var _players: Array[PlayerState]


func before_each() -> void:
	var roles: Array[RoleDef] = [
		TestFixtures.role(Teams.Kind.DEMON, Roles.IMP, ImpAbility.new()),
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.MAYOR, MayorAbility.new()),
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.CHEF),
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.SOLDIER, SoldierAbility.new()),
		TestFixtures.role(Teams.Kind.MINION, Roles.POISONER, PoisonerAbility.new()),
		TestFixtures.role(Teams.Kind.MINION, Roles.SPY, SpyAbility.new()),
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.EMPATH),
	]
	_players = TestFixtures.start(roles)
	GameManager.set_phase(Phases.NIGHT)


func after_each() -> void:
	GameManager.reset()


func _attack(by: int, on: int) -> void:
	_players[by].ability.act([_players[on]] as Array[PlayerState])


func _dead_seats() -> Array:
	return TestFixtures.seats(
		_players.filter(func(p: PlayerState) -> bool: return not p.is_in_play())
	)


func test_it_imp_01_attack_on_the_mayor_kills_one_player_and_asks_once() -> void:
	var asked: Array[StringName] = []
	GameManager.storyteller = func(_options: Array, reason: StringName) -> Variant:
		asked.append(reason)
		return _players[2]

	_attack(0, 1)
	assert_eq(_dead_seats(), [2])
	assert_eq(asked, [ChoiceReasons.MAYOR_REDIRECT] as Array[StringName])


func test_it_imp_02_redirect_onto_the_soldier_kills_nobody() -> void:
	GameManager.storyteller = func(_options: Array, _reason: StringName) -> Variant:
		return _players[3]
	_attack(0, 1)
	assert_eq(_dead_seats(), [])


func test_it_imp_03_attacking_a_dead_player_kills_nobody() -> void:
	_players[2].alive = false
	assert_true(_players[0].ability.can_target(_players[2]), "a way to skip the kill")
	_attack(0, 2)
	assert_eq(_dead_seats(), [2])


func test_it_imp_04_killing_themselves_passes_the_role_to_the_chosen_minion() -> void:
	var offered: Array = []
	GameManager.storyteller = func(options: Array, _reason: StringName) -> Variant:
		offered.append_array(options)
		return _players[5]

	_attack(0, 0)
	assert_eq(TestFixtures.seats(offered), [4, 5], "only the Minions")
	assert_eq(_players[5].role.id, Roles.IMP)
	assert_eq(_players[4].role.id, Roles.POISONER)
	assert_eq(GameManager.winner, Winners.NONE)

	_attack(5, 2)
	assert_eq(_dead_seats(), [0, 2], "the new Imp can kill")


func test_it_imp_05_a_dead_minion_cannot_take_over() -> void:
	_players[4].alive = false
	_attack(0, 0)
	assert_eq(_players[4].role.id, Roles.POISONER)
	assert_eq(_players[5].role.id, Roles.IMP)


func test_it_imp_06_no_living_minion_means_good_wins() -> void:
	_players[4].alive = false
	_players[5].alive = false
	_attack(0, 0)
	assert_eq(GameManager.winner, Winners.GOOD)


func test_it_imp_07_executed_imp_does_not_pass_the_role() -> void:
	GameManager.execute(_players[0])
	assert_eq(GameManager.winner, Winners.GOOD)


func test_it_imp_08_protected_imp_survives_and_keeps_the_role() -> void:
	GameManager.add_status(_players[0], Statuses.PROTECTED)
	_attack(0, 0)
	assert_true(_players[0].alive)
	assert_eq(_players[4].role.id, Roles.POISONER)


func test_it_imp_09_the_new_imp_loses_their_old_ability() -> void:
	GameManager.storyteller = func(options: Array, reason: StringName) -> Variant:
		return _players[5] if reason == ChoiceReasons.IMP_STARPASS else options.back()
	_attack(0, 0)

	var seen := Reveal.of(RevealKinds.ROLE, _players[5], _players[6])
	assert_eq(seen.id(), Roles.IMP, "no longer registers as good like the Spy")


func test_it_imp_10_death_passed_on_from_the_mayor_passes_the_role() -> void:
	GameManager.storyteller = func(_options: Array, reason: StringName) -> Variant:
		return _players[0] if reason == ChoiceReasons.MAYOR_REDIRECT else _players[4]
	_attack(0, 1)
	assert_eq(_dead_seats(), [0])
	assert_eq(_players[4].role.id, Roles.IMP)
	assert_eq(GameManager.winner, Winners.NONE, "or the Storyteller's choice would win it for good")
