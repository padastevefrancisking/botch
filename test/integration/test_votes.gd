extends GutTest
## IT-VOTES: raising hands and counting them. Each dead player has one last vote for the whole game.
## Seats: 0 Butler, 1 Chef (dead), 2 Empath, 3 Imp.

var _players: Array[PlayerState]
var _round: VoteRound


func before_each() -> void:
	_players = TroubleBrewing.start([Roles.BUTLER, Roles.CHEF, Roles.EMPATH, Roles.IMP])
	_players[1].alive = false
	_round = VoteRound.new()


func after_each() -> void:
	GameManager.reset()


func _raise(seat: int) -> void:
	GameManager.raise_hand(_players[seat], _round)


func test_it_votes_01_rule_23_counting_spends_the_last_vote() -> void:
	_raise(1)
	_raise(2)
	assert_eq(GameManager.count_votes(_round), 2)

	_round = VoteRound.new()
	_raise(1)
	_raise(2)
	assert_eq(GameManager.count_votes(_round), 1, "only the living player can vote again")


func test_it_votes_02_rule_23_lowering_the_hand_in_time_keeps_the_last_vote() -> void:
	_raise(1)
	GameManager.lower_hand(_players[1], _round)
	assert_eq(GameManager.count_votes(_round), 0)
	assert_true(_players[1].has_ghost_vote)


func test_it_votes_03_raising_a_hand_twice_is_one_vote() -> void:
	_raise(2)
	_raise(2)
	assert_eq(GameManager.count_votes(_round), 1)


func test_it_votes_04_rule_40_leaving_before_the_count_loses_the_vote() -> void:
	_raise(2)
	_players[2].departed = true
	assert_eq(GameManager.count_votes(_round), 0)


func test_it_votes_05_dead_butler_votes_once_without_their_master() -> void:
	_players[0].ability.act([_players[2]] as Array[PlayerState])
	_players[0].alive = false
	_raise(0)
	assert_eq(GameManager.count_votes(_round), 1)
	assert_false(GameManager.can_vote(_players[0], VoteRound.new()))
