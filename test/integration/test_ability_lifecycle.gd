extends GutTest
## IT-ABIL: each player gets their own ability copy, and copies stop listening when a game ends.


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


func test_it_abil_03_old_players_are_forgotten() -> void:
	var old := _play_and_forget()
	assert_eq(old.size(), 14)
	for ref in old:
		assert_null(ref.get_ref())


## Plays a game in which abilities hold on to players, and starts over. Its own function, because a
## variable that still has a player would keep them alive.
func _play_and_forget() -> Array[WeakRef]:
	var players := TroubleBrewing.start(
		[
			Roles.DRUNK,
			Roles.POISONER,
			Roles.UNDERTAKER,
			Roles.CHEF,
			Roles.SCARLET_WOMAN,
			Roles.MONK,
			Roles.IMP
		]
	)
	GameManager.prepare()
	GameManager.set_phase(Phases.NIGHT)
	players[1].ability.act([players[2]] as Array[PlayerState])
	GameManager.execute(players[3])
	GameManager.depart(players[6])

	var out: Array[WeakRef] = []
	for player in players:
		out.append(weakref(player))
		out.append(weakref(player.ability))
	GameManager.reset()
	return out
