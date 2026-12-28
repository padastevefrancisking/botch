extends GutTest
## UT-VQ: who may vote, from rules.md §5 and RULE-40. Before any ability changes the query.


func _query_for(voter: PlayerState) -> VoteQuery:
	return VoteQuery.new(voter, VoteRound.new(voter, voter))


func test_ut_vq_01_rule_22_living_player_votes_once() -> void:
	var query := _query_for(TestFixtures.player(0))
	assert_true(query.allowed)
	assert_eq(query.weight, 1)


func test_ut_vq_02_rule_23_dead_player_has_a_last_vote() -> void:
	var voter := TestFixtures.player(0)
	voter.alive = false
	assert_true(_query_for(voter).allowed)


func test_ut_vq_03_rule_23_spent_last_vote_cannot_vote() -> void:
	var voter := TestFixtures.player(0)
	voter.alive = false
	voter.has_ghost_vote = false
	assert_false(_query_for(voter).allowed)


func test_ut_vq_04_rule_40_departed_player_cannot_vote() -> void:
	var voter := TestFixtures.player(0)
	voter.departed = true
	assert_true(voter.has_ghost_vote, "precondition: last vote unused")
	assert_false(_query_for(voter).allowed)
