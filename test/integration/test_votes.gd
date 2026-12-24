extends GutTest
## IT-VOTES: raising hands and counting them. Each dead player has one last vote for the whole game.
## Seats: 0 Butler, 1 Chef (dead), 2 Empath, 3 Imp.

var _players: Array[PlayerState]


func before_each() -> void:
	_players = TroubleBrewing.start([Roles.BUTLER, Roles.CHEF, Roles.EMPATH, Roles.IMP])
	_players[1].alive = false
	_open_vote(2)


func after_each() -> void:
	GameManager.reset()


## Seat [param seat] nominates themselves on a new day.
func _open_vote(seat: int) -> void:
	GameManager.end_night()
	GameManager.set_phase(Phases.NOMINATIONS)
	GameManager.day.nominate(_players[seat], _players[seat])


func _raise(seat: int) -> void:
	GameManager.day.raise_hand(_players[seat])


func _count() -> int:
	GameManager.day.close_vote()
	return GameManager.day.votes.back().final_count


func test_it_votes_01_rule_23_counting_spends_the_last_vote() -> void:
	_raise(1)
	_raise(2)
	assert_eq(_count(), 2)

	GameManager.day.nominate(_players[3], _players[3])
	_raise(1)
	_raise(2)
	assert_eq(_count(), 1, "only the living player can vote again")


func test_it_votes_02_rule_23_lowering_the_hand_in_time_keeps_the_last_vote() -> void:
	_raise(1)
	GameManager.day.lower_hand(_players[1])
	assert_eq(_count(), 0)
	assert_true(_players[1].has_ghost_vote)


func test_it_votes_03_raising_a_hand_twice_is_one_vote() -> void:
	_raise(2)
	_raise(2)
	assert_eq(_count(), 1)


func test_it_votes_04_rule_40_leaving_before_the_count_loses_the_vote() -> void:
	_raise(2)
	_players[2].departed = true
	assert_eq(_count(), 0)


func test_it_votes_05_dead_butler_votes_once_without_their_master() -> void:
	_players[0].ability.act([_players[2]] as Array[PlayerState])
	_players[0].alive = false
	_raise(0)
	assert_eq(_count(), 1)

	GameManager.day.nominate(_players[3], _players[3])
	assert_false(GameManager.day.can_vote(_players[0]))
