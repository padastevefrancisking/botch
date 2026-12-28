extends GutTest
## IT-BUTLER: the Butler (BotC) picks a Master each night. The game marks the Master, but doesn't
## stop the Butler from voting without them. Seats: 0 Butler, 1 Chef, 2 Empath, 3 Imp.

var _players: Array[PlayerState]


func before_each() -> void:
	var roles: Array[RoleDef] = [
		TestFixtures.role(Teams.Kind.OUTSIDER, Roles.BUTLER, ButlerAbility.new()),
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.CHEF),
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.EMPATH),
		TestFixtures.role(Teams.Kind.DEMON, Roles.IMP),
	]
	_players = TestFixtures.start(roles)
	GameManager.start_night()


func after_each() -> void:
	GameManager.reset()


func _serve(seat: int) -> void:
	_players[0].ability.act([_players[seat]] as Array[PlayerState])


func _masters() -> Array:
	return TestFixtures.seats(
		_players.filter(func(p: PlayerState) -> bool: return p.has_status(Statuses.MASTER))
	)


func test_it_butler_01_has_one_master_at_a_time() -> void:
	_serve(1)
	GameManager.end_night()
	assert_eq(_masters(), [1], "lasts through the day")

	GameManager.start_night()
	_serve(2)
	assert_eq(_masters(), [2])


func test_it_butler_02_can_pick_a_dead_player_but_not_themselves() -> void:
	_players[1].alive = false
	_players[2].departed = true
	assert_true(_players[0].ability.can_target(_players[1]), "they may still have a last vote")
	assert_false(_players[0].ability.can_target(_players[0]))
	assert_false(_players[0].ability.can_target(_players[2]), "someone who left")


func test_it_butler_03_may_vote_without_their_master() -> void:
	_serve(1)
	GameManager.set_phase(Phases.NOMINATIONS)
	GameManager.day.nominate(_players[1], _players[2])
	GameManager.day.raise_hand(_players[0])
	GameManager.day.close_vote()
	assert_eq(GameManager.day.votes[0].final_count, 1)


func test_it_butler_04_a_new_night_clears_the_master_but_not_the_red_herring() -> void:
	_serve(1)
	GameManager.add_status(_players[1], Statuses.RED_HERRING)
	GameManager.end_night()
	GameManager.start_night()
	assert_eq(_masters(), [])
	assert_true(_players[1].has_status(Statuses.RED_HERRING), "it lasts all game")
