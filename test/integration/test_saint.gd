extends GutTest
## IT-SAINT: if the Saint (BotC) dies by execution, their team loses.
## Seats: 0 Saint, 1 Chef, 2 Slayer, 3 Poisoner, 4 Imp.

var _players: Array[PlayerState]


func before_each() -> void:
	watch_signals(EventBus)
	var roles: Array[RoleDef] = [
		TestFixtures.role(Teams.Kind.OUTSIDER, Roles.SAINT, SaintAbility.new()),
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.CHEF),
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.SLAYER),
		TestFixtures.role(Teams.Kind.MINION, Roles.POISONER),
		TestFixtures.role(Teams.Kind.DEMON, Roles.IMP),
	]
	_players = TestFixtures.start(roles)


func after_each() -> void:
	GameManager.reset()


func test_it_saint_01_executed_saint_loses_the_game() -> void:
	GameManager.execute(_players[0])
	assert_eq(GameManager.winner, Winners.EVIL)
	assert_eq(GameManager.phase, Phases.GAME_OVER)
	assert_signal_emit_count(EventBus, "game_over", 1)


func test_it_saint_02_poisoned_saint_is_executed_safely() -> void:
	GameManager.add_status(_players[0], Statuses.POISONED)
	GameManager.execute(_players[0])
	assert_false(_players[0].alive)
	assert_eq(GameManager.winner, Winners.NONE)


func test_it_saint_03_other_deaths_are_harmless() -> void:
	for cause: StringName in [DeathCauses.DEMON, DeathCauses.SLAYER]:
		_players[0].alive = true
		GameManager.kill(_players[0], null, cause)
		assert_false(_players[0].alive)
		assert_eq(GameManager.winner, Winners.NONE, cause)


func test_it_saint_04_executing_a_dead_saint_is_harmless() -> void:
	GameManager.kill(_players[0], _players[4], DeathCauses.DEMON)
	GameManager.execute(_players[0])
	assert_eq(GameManager.winner, Winners.NONE, "they don't die again")


func test_it_saint_05_someone_elses_execution_is_harmless() -> void:
	GameManager.execute(_players[1])
	assert_eq(GameManager.winner, Winners.NONE)

	# Bring the Chef back, so 3 are left and evil doesn't win on numbers
	_players[1].alive = true
	_players[0].alive = false
	GameManager.execute(_players[2])
	assert_eq(GameManager.winner, Winners.NONE, "even with a dead Saint in the game")
