extends GutTest
## UT-VOTE: when a nomination goes on the block, from rules.md §5.


func test_ut_vote_01_rule_24_needs_half_the_living_rounded_up() -> void:
	var cases := {5: 3, 6: 3, 7: 4, 15: 8}
	for living in cases:
		assert_eq(Voting.needed(living), cases[living], "%d living" % living)


func test_ut_vote_02_rule_24_below_threshold_is_not_on_block() -> void:
	assert_false(Voting.is_on_block(2, 5, 0))


func test_ut_vote_03_rule_24_beating_the_earlier_best_goes_on_block() -> void:
	assert_true(Voting.is_on_block(4, 5, 3))


func test_ut_vote_04_rule_25_tying_the_earlier_best_is_not_on_block() -> void:
	assert_false(Voting.is_on_block(3, 5, 3))
