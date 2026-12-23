extends GutTest
## IT-DEPART: a player leaving mid-game (RULE-40). Pending until there's a function for it: setting
## [member PlayerState.departed] alone doesn't tell anyone.


func test_it_depart_01_rule_40_demon_leaving_wins_for_good_at_once() -> void:
	pending("Needs depart: no Scarlet Woman, so good wins without waiting for the next death")


func test_it_depart_02_poisoner_leaving_ends_the_poison() -> void:
	pending("Needs depart: the poisoned player is healthy again")


func test_it_depart_03_leaving_is_not_a_death() -> void:
	pending("Needs depart: the Undertaker, Ravenkeeper and Saint don't react")


func test_it_depart_04_rule_40_scarlet_woman_takes_over_from_a_leaving_demon() -> void:
	pending("Needs depart: the Scarlet Woman becomes the Imp at 5 alive, and nobody wins")


func test_it_depart_05_rule_40_scarlet_woman_needs_five_alive() -> void:
	pending("Needs depart: good wins if the Imp leaves at 4 alive")


func test_it_depart_06_rule_40_other_minions_do_not_take_over() -> void:
	pending("Needs depart: good wins, and the Poisoner stays the Poisoner")
