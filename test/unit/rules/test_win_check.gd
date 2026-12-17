extends GutTest
## UT-WIN: who wins, from rules.md §6. Seat 0 is the Fiend (Demon) in every game here.

const FIEND := Teams.Kind.DEMON
const MINION := Teams.Kind.MINION
const TOWN := Teams.Kind.TOWNSFOLK


func _five() -> Array[PlayerState]:
	return TestFixtures.players([FIEND, MINION, TOWN, TOWN, TOWN])


func test_ut_win_01_rule_30_good_wins_when_fiend_dies() -> void:
	var players := _five()
	players[0].alive = false
	assert_eq(WinCheck.check(players), Winners.GOOD)


func test_ut_win_02_rule_40_good_wins_when_fiend_departs() -> void:
	var players := _five()
	players[0].departed = true
	assert_eq(WinCheck.check(players), Winners.GOOD, "a departed Fiend counts as dead")


func test_ut_win_03_rule_31_evil_wins_at_two_living_with_fiend() -> void:
	var players := _five()
	for seat in [1, 2, 3]:
		players[seat].alive = false
	assert_eq(WinCheck.check(players), Winners.EVIL)


func test_ut_win_04_rule_31_three_living_is_not_over() -> void:
	var players := _five()
	players[1].alive = false
	players[2].alive = false
	assert_eq(WinCheck.check(players), Winners.NONE)


func test_ut_win_05_rule_32_good_wins_when_both_conditions_meet() -> void:
	# The Fiend dies at 3 living: 2 remain (evil's count) but the Fiend is gone (good's).
	var players := _five()
	players[2].alive = false
	players[3].alive = false
	players[0].alive = false
	assert_eq(WinCheck.check(players), Winners.GOOD)


func test_ut_win_06_rule_40_departed_players_are_not_living() -> void:
	var players := _five()
	players[2].departed = true
	players[3].departed = true
	players[4].alive = false
	# Seats 0-3 still have alive == true, but only the Fiend and seat 1 are in play.
	assert_eq(WinCheck.check(players), Winners.EVIL)
