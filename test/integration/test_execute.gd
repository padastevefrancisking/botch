extends GutTest
## IT-EXEC: GameManager.execute. An execution is announced even when nobody dies, and a living
## player executed dies like any other death. Two Townsfolk.

var _players: Array[PlayerState]


func before_each() -> void:
	watch_signals(EventBus)
	_players = TestFixtures.start(TestFixtures.roles([Teams.Kind.TOWNSFOLK, Teams.Kind.TOWNSFOLK]))


func after_each() -> void:
	GameManager.reset()


func test_it_exec_01_living_player_is_executed_and_dies() -> void:
	GameManager.execute(_players[1])
	assert_false(_players[1].alive)
	assert_signal_emitted_with_parameters(EventBus, "player_executed", [&"p1"])
	assert_signal_emitted_with_parameters(EventBus, "player_died", [&"p1", DeathCauses.EXECUTION])


func test_it_exec_02_dead_player_is_executed_but_does_not_die_again() -> void:
	_players[1].alive = false
	GameManager.execute(_players[1])
	# Still the day's execution, but nobody died, so the Undertaker learns nothing
	assert_signal_emitted_with_parameters(EventBus, "player_executed", [&"p1"])
	assert_signal_not_emitted(EventBus, "player_died")


func test_it_exec_03_departed_player_is_not_executed() -> void:
	_players[1].departed = true
	GameManager.execute(_players[1])
	assert_true(_players[1].alive)
	assert_signal_not_emitted(EventBus, "player_executed")
	assert_signal_not_emitted(EventBus, "player_died")


func test_it_exec_04_execution_is_announced_before_the_death() -> void:
	var heard: Array[StringName] = []
	var on_executed := func(_id: StringName) -> void: heard.append(&"executed")
	var on_died := func(_id: StringName, _cause: StringName) -> void: heard.append(&"died")
	EventBus.player_executed.connect(on_executed)
	EventBus.player_died.connect(on_died)

	GameManager.execute(_players[1])
	EventBus.player_executed.disconnect(on_executed)
	EventBus.player_died.disconnect(on_died)
	assert_eq(heard, [&"executed", &"died"], "a death can end the game, so announce first")
