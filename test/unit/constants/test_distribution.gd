extends GutTest
## UT-DIST: team counts per player count (rules.md RULE-03, RULE-06).

const T := Distribution.TOWNSFOLK_KEY
const O := Distribution.OUTSIDER_KEY
const M := Distribution.MINION_KEY
const D := Distribution.DEMON_KEY

## The RULE-03 table: players -> [Village, Strays, Cultists, Fiend].
const RULE_03 := {
	5: [3, 0, 1, 1],
	6: [4, 0, 1, 1],
	7: [4, 1, 1, 1],
	8: [5, 1, 1, 1],
	9: [5, 1, 2, 1],
	10: [6, 1, 2, 1],
	11: [6, 2, 2, 1],
	12: [7, 2, 2, 1],
	13: [7, 2, 3, 1],
	14: [8, 2, 3, 1],
	15: [9, 2, 3, 1],
}


func test_ut_dist_01_rule_03_every_row_adds_up_to_the_player_count() -> void:
	var counts: Array = Distribution.DISTRIBUTION_BY_PLAYER.keys()
	counts.sort()
	assert_eq(counts, range(5, 16), "one row per player count, 5 to 15")
	for players in counts:
		var row: Dictionary = Distribution.DISTRIBUTION_BY_PLAYER[players]
		assert_eq(row[T] + row[O] + row[M] + row[D], players, "%d players" % players)


func test_ut_dist_02_rule_06_exactly_one_fiend() -> void:
	for players in Distribution.DISTRIBUTION_BY_PLAYER:
		assert_eq(Distribution.DISTRIBUTION_BY_PLAYER[players][D], 1, "%d players" % players)


## Expected to fail until D-1 is fixed: the code still has a different table.
func test_ut_dist_03_rule_03_matches_the_rules_table() -> void:
	for players in RULE_03:
		var row: Dictionary = Distribution.DISTRIBUTION_BY_PLAYER.get(players, {})
		assert_eq(
			[row.get(T), row.get(O), row.get(M), row.get(D)],
			RULE_03[players],
			"%d players: [Village, Strays, Cultists, Fiend]" % players
		)
