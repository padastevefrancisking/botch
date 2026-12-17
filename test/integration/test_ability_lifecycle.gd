extends GutTest
## IT-ABIL: each player gets their own ability copy, and copies stop listening when a game ends
## (roster-draft "signal" pattern; per-copy state such as the Diviner's decoy, roster-draft §7).


func after_each() -> void:
	GameManager.reset()


func _listener_game() -> Array[PlayerState]:
	var shared := TestFixtures.role(
		Teams.Kind.TOWNSFOLK, &"ROLE_TEST_LISTENER", TestFixtures.DeathListener.new()
	)
	var roles: Array[RoleDef] = [shared, shared, TestFixtures.role(Teams.Kind.DEMON)]
	return TestFixtures.start(roles)


func test_it_abil_01_players_with_the_same_role_get_separate_abilities() -> void:
	var players := _listener_game()
	assert_ne(players[0].ability, players[1].ability)
	assert_ne(players[0].ability, players[0].role.ability, "the role's ability is a template")
	assert_eq(players[0].ability.me, players[0])
	assert_eq(players[1].ability.me, players[1])


func test_it_abil_02_abilities_stop_listening_when_the_game_resets() -> void:
	var players := _listener_game()
	var old_listener: TestFixtures.DeathListener = players[0].ability
	GameManager.kill(players[2], null, DeathCauses.EXECUTION)
	assert_eq(old_listener.heard, 1, "listens during its game")

	var next := _listener_game()
	GameManager.kill(next[2], null, DeathCauses.EXECUTION)
	assert_eq(old_listener.heard, 1, "an old game's ability hears nothing from the new one")
	assert_eq((next[0].ability as TestFixtures.DeathListener).heard, 1)
