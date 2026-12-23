extends GutTest
## IT-DAY: nominations, the block and the execution (BotC). Pending until there's a Day to hold
## them.
## Raising hands and counting them already work, see IT-VOTES.


func test_it_day_01_rule_20_dead_player_cannot_nominate_the_virgin() -> void:
	pending("Needs Day: it doesn't count, and the Virgin keeps their ability")


func test_it_day_02_rule_20_dead_player_can_be_nominated() -> void:
	pending("Needs Day: executing them counts as today's execution, though nobody dies")


func test_it_day_03_rule_21_one_nomination_each_way_per_day() -> void:
	pending("Needs Day: nobody nominates twice or is nominated twice, until the next day")


func test_it_day_04_rule_25_tie_clears_the_block() -> void:
	pending("Needs Day: 3 votes, then 3 votes, and nobody is executed")


func test_it_day_05_rule_24_third_nomination_must_beat_the_tie() -> void:
	pending("Needs Day: after two at 3 votes, 3 more isn't enough but 4 is")


func test_it_day_06_virgins_execution_ends_nominations() -> void:
	pending("Needs Day: whoever was on the block is safe, because there's one execution a day")


func test_it_day_07_rule_23_last_vote_is_gone_on_later_days() -> void:
	pending("Needs Day: a dead player who voted yesterday can't vote today")


func test_it_day_08_tied_vote_wins_for_the_mayor() -> void:
	pending("Needs Day: 3 alive and a tie means no execution, so good wins")
