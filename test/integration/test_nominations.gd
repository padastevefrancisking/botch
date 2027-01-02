extends GutTest
## IT-DAY: nominations, the block and the execution (BotC). Raising hands and counting them are in
## IT-VOTES.
## Seats: 0 Virgin, 1 Chef, 2 Empath, 3 Mayor, 4 Butler, 5 Imp. 6 alive, so 3 votes are needed.

var _players: Array[PlayerState]


func before_each() -> void:
	_players = TroubleBrewing.start(
		[Roles.VIRGIN, Roles.CHEF, Roles.EMPATH, Roles.MAYOR, Roles.BUTLER, Roles.IMP]
	)
	_dawn()


func after_each() -> void:
	GameManager.reset()


func _dawn() -> void:
	GameManager.end_night()
	GameManager.set_phase(Phases.NOMINATIONS)


## Seat [param by] nominates seat [param who], and [param seats] vote.
func _vote(by: int, who: int, seats: Array) -> void:
	GameManager.day.nominate(_players[by], _players[who])
	for seat: int in seats:
		GameManager.day.raise_hand(_players[seat])
	GameManager.day.close_vote()


func test_it_day_01_rule_20_dead_player_cannot_nominate_the_virgin() -> void:
	_players[1].alive = false
	GameManager.day.nominate(_players[1], _players[0])
	assert_eq(GameManager.day.votes.size(), 0)

	GameManager.day.nominate(_players[2], _players[0])
	assert_false(_players[2].alive, "the Virgin still had their ability")


func test_it_day_02_rule_20_dead_player_can_be_nominated() -> void:
	_players[1].alive = false
	watch_signals(EventBus)
	_vote(2, 1, [2, 3, 4])
	GameManager.day.end()
	assert_eq(GameManager.day.executed, _players[1])
	assert_signal_not_emitted(EventBus, "player_died")


func test_it_day_03_rule_21_one_nomination_each_way_per_day() -> void:
	_vote(1, 2, [])
	assert_false(GameManager.day.can_nominate(_players[1], _players[3]), "nominated already")
	assert_false(GameManager.day.can_nominate(_players[3], _players[2]), "was nominated already")
	assert_true(GameManager.day.can_nominate(_players[2], _players[1]), "the other way round")

	_dawn()
	assert_true(GameManager.day.can_nominate(_players[1], _players[2]), "a new day")


func test_it_day_04_rule_25_tie_clears_the_block() -> void:
	_vote(1, 2, [1, 3, 4])
	assert_eq(GameManager.day.on_block, _players[2])
	_vote(3, 4, [1, 2, 3])
	assert_null(GameManager.day.on_block)


func test_it_day_05_rule_24_third_nomination_must_beat_the_tie() -> void:
	_vote(1, 2, [1, 3, 4])
	_vote(3, 4, [1, 2, 3])
	_vote(4, 1, [2, 3, 4])
	assert_null(GameManager.day.on_block, "3 again isn't enough")
	_vote(2, 3, [1, 2, 4, 5])
	assert_eq(GameManager.day.on_block, _players[3])


func test_it_day_06_virgins_execution_ends_nominations() -> void:
	_vote(1, 4, [1, 2, 3])
	GameManager.day.nominate(_players[2], _players[0])
	assert_false(_players[2].alive)
	assert_eq(GameManager.phase, Phases.NOMINATIONS, "no vote on the Virgin")
	assert_false(GameManager.day.can_nominate(_players[3], _players[1]))

	GameManager.day.end()
	assert_true(_players[4].alive, "one execution a day")


func test_it_day_07_rule_23_last_vote_is_gone_on_later_days() -> void:
	_players[1].alive = false
	_vote(2, 3, [1])
	_dawn()
	GameManager.day.nominate(_players[2], _players[3])
	assert_false(GameManager.day.can_vote(_players[1]))
	assert_eq(GameManager.days.size(), 2, "yesterday is kept")


func test_it_day_08_tied_vote_wins_for_the_mayor() -> void:
	for seat in [0, 1, 2]:
		_players[seat].alive = false
	_vote(3, 5, [3, 4])
	_vote(5, 4, [5, 0])
	GameManager.day.end()
	assert_eq(GameManager.winner, Winners.GOOD)


func test_it_day_09_day_cannot_end_during_a_vote() -> void:
	_vote(1, 2, [1, 3, 4])
	GameManager.day.nominate(_players[3], _players[4])
	GameManager.day.end()
	assert_true(_players[2].alive, "the vote could still save them")


func test_it_day_10_executing_a_dead_player_is_the_days_execution() -> void:
	_players[1].alive = false
	_vote(2, 1, [2, 3, 4])
	GameManager.day.end()
	GameManager.set_phase(Phases.NOMINATIONS)
	assert_false(GameManager.day.can_nominate(_players[3], _players[4]), "one execution a day")


## Seat 2 is on the block with 4 votes. Then seat 1 is nominated, [param seats] raise their hands,
## and seat 1 leaves before the vote is closed.
func _nominee_leaves(seats: Array) -> void:
	_vote(0, 2, [0, 2, 3, 4])
	GameManager.day.nominate(_players[3], _players[1])
	for seat: int in seats:
		GameManager.day.raise_hand(_players[seat])
	GameManager.depart(_players[1])
	GameManager.day.close_vote()


func test_it_votes_06_rule_40_nominee_leaves_with_the_most_votes() -> void:
	_nominee_leaves([0, 2, 3, 4, 5])
	assert_eq(GameManager.phase, Phases.NOMINATIONS)
	assert_eq(GameManager.day.on_block, _players[2])
	GameManager.day.end()
	assert_eq(GameManager.day.executed, _players[2])


func test_it_votes_07_rule_40_nominee_leaves_with_a_tie() -> void:
	_nominee_leaves([0, 2, 3, 4])
	assert_eq(GameManager.day.on_block, _players[2])


func test_it_votes_08_rule_23_rule_40_dead_voter_keeps_their_last_vote() -> void:
	_players[4].alive = false
	GameManager.day.nominate(_players[3], _players[1])
	GameManager.day.raise_hand(_players[4])
	GameManager.depart(_players[1])
	GameManager.day.close_vote()
	assert_eq(GameManager.phase, Phases.NOMINATIONS)
	assert_true(_players[4].has_ghost_vote)


func test_it_votes_09_rule_40_next_nominee_still_has_to_beat_the_block() -> void:
	_nominee_leaves([0, 2, 3, 4, 5])
	assert_false(GameManager.day.nominators().has(_players[3]), "their nomination is used")
	_vote(4, 5, [0, 2, 3, 4])
	assert_null(GameManager.day.on_block, "a tie with the 4 from before")
