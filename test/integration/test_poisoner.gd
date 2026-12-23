extends GutTest
## IT-POISONER: the Poisoner (BotC) poisons a player tonight and tomorrow. The poison ends early if
## the Poisoner loses their ability.
## Seats: 0 Poisoner, 1 Saint, 2 Ravenkeeper, 3 Soldier, 4 Chef, 5 Imp.

var _players: Array[PlayerState]


func before_each() -> void:
	var roles: Array[RoleDef] = [
		TestFixtures.role(Teams.Kind.MINION, Roles.POISONER, PoisonerAbility.new()),
		TestFixtures.role(Teams.Kind.OUTSIDER, Roles.SAINT, SaintAbility.new()),
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.RAVENKEEPER, RavenkeeperAbility.new()),
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.SOLDIER, SoldierAbility.new()),
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.CHEF),
		TestFixtures.role(Teams.Kind.DEMON, Roles.IMP, ImpAbility.new()),
	]
	_players = TestFixtures.start(roles)
	GameManager.start_night()
	GameManager.set_phase(Phases.NIGHT)


func after_each() -> void:
	GameManager.reset()


func _act(by: int, on: int) -> void:
	_players[by].ability.act([_players[on]] as Array[PlayerState])


func _is_poisoned(seat: int) -> bool:
	return _players[seat].has_status(Statuses.POISONED)


func test_it_poisoner_01_poison_moves_to_the_new_target_each_night() -> void:
	_act(0, 3)
	GameManager.end_night()
	assert_true(_is_poisoned(3), "lasts through the day")

	GameManager.start_night()
	_act(0, 4)
	assert_false(_is_poisoned(3))
	assert_true(_is_poisoned(4))


func test_it_poisoner_02_can_pick_anyone_who_has_not_left() -> void:
	_players[3].alive = false
	_players[4].departed = true
	assert_true(_players[0].ability.can_target(_players[0]), "themselves")
	assert_true(_players[0].ability.can_target(_players[3]), "a dead player")
	assert_false(_players[0].ability.can_target(_players[4]), "someone who left")


func test_it_poisoner_03_poisoned_soldier_can_be_killed() -> void:
	_act(0, 3)
	_act(5, 3)
	assert_false(_players[3].alive)


func test_it_poisoner_04_poison_ends_when_the_poisoner_dies() -> void:
	_act(0, 3)
	_act(5, 0)
	assert_false(_is_poisoned(3))
	_act(5, 3)
	assert_true(_players[3].alive, "the Soldier is safe again")


func test_it_poisoner_05_the_targets_own_death_does_not_cure_them() -> void:
	_act(0, 2)
	_act(5, 2)
	assert_true(_is_poisoned(2), "or the Ravenkeeper would learn the truth")

	_act(0, 1)
	GameManager.execute(_players[1])
	assert_eq(GameManager.winner, Winners.NONE, "a poisoned Saint is executed safely")


func test_it_poisoner_06_poison_ends_when_the_poisoner_becomes_the_imp() -> void:
	_act(0, 3)
	_act(5, 5)
	assert_eq(_players[0].role.id, Roles.IMP)
	assert_false(_is_poisoned(3))
	assert_eq(GameManager.winner, Winners.NONE)
