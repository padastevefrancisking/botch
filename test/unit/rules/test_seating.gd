extends GutTest
## UT-SEAT: a player's two living neighbours (Lamplighter, rules.md §7).


func _neighbour_seats(players: Array[PlayerState], seat: int) -> Array:
	return TestFixtures.seats(Seating.living_neighbours(players, players[seat]))


func test_ut_seat_01_neighbours_wrap_around_the_circle() -> void:
	var players := TestFixtures.town(5)
	assert_eq(_neighbour_seats(players, 0), [1, 4])
	assert_eq(_neighbour_seats(players, 4), [0, 3])


func test_ut_seat_02_rule_40_skips_dead_and_departed() -> void:
	var players := TestFixtures.town(7)
	players[3].alive = false
	players[4].alive = false
	players[5].departed = true
	assert_eq(_neighbour_seats(players, 2), [1, 6])


func test_ut_seat_03_two_in_play_lists_the_other_once() -> void:
	var players := TestFixtures.town(5)
	for seat in [1, 3, 4]:
		players[seat].alive = false
	assert_eq(_neighbour_seats(players, 0), [2])


func test_ut_seat_04_nobody_else_in_play() -> void:
	var players := TestFixtures.town(5)
	for seat in [1, 2, 3, 4]:
		players[seat].alive = false
	assert_eq(_neighbour_seats(players, 0), [])


func test_ut_seat_05_dead_player_still_has_living_neighbours() -> void:
	# The Lamplighter may choose a dead player; their living neighbours still count.
	var players := TestFixtures.town(5)
	players[2].alive = false
	assert_eq(_neighbour_seats(players, 2), [1, 3])


func test_ut_seat_06_player_not_in_game_has_no_neighbours() -> void:
	var players := TestFixtures.town(5)
	var stranger := TestFixtures.player(9)
	assert_eq(Seating.living_neighbours(players, stranger), [])


## Seats in [param seats] are the ones that match, out of [param count] Townsfolk.
func _pairs(count: int, seats: Array) -> int:
	var players := TestFixtures.town(count)
	var matching: Array[PlayerState] = []
	for seat: int in seats:
		matching.append(players[seat])
	return Seating.count_pairs(players, matching)


func test_ut_seat_07_pairs_wrap_around_and_overlap() -> void:
	assert_eq(_pairs(5, [4, 0]), 1, "the last and first seats are a pair")
	assert_eq(_pairs(5, [3, 4, 0]), 2, "three in a row are two pairs")


func test_ut_seat_08_small_and_full_circles() -> void:
	assert_eq(_pairs(5, [0, 1, 2, 3, 4]), 5, "everyone matches: one pair per seat")
	assert_eq(_pairs(2, [0, 1]), 1, "two players are one pair, not two")
	assert_eq(_pairs(1, [0]), 0)


func test_ut_seat_09_players_out_of_play_are_skipped() -> void:
	var players := TestFixtures.town(5)
	players[1].alive = false
	var matching: Array[PlayerState] = [players[0], players[1], players[2]]
	assert_eq(Seating.count_pairs(players, matching), 1, "seats 0 and 2 become neighbours")
