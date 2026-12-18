extends GutTest
## IT-TELL: giving information to a player, true or (when hexed) the Storyteller's pick
## (rules.md glossary "Hexed", RULE-50).

var _players: Array[PlayerState]
## Every [code][options, reason][/code] the Storyteller was asked about.
var _asked: Array = []


func before_each() -> void:
	_asked.clear()
	watch_signals(EventBus)
	_players = TestFixtures.start(
		TestFixtures.roles(
			[Teams.Kind.TOWNSFOLK, Teams.Kind.MINION, Teams.Kind.TOWNSFOLK, Teams.Kind.TOWNSFOLK]
		)
	)
	GameManager.storyteller = _record_and_pick_last


func after_each() -> void:
	GameManager.reset()


func _record_and_pick_last(options: Array, reason: StringName) -> Variant:
	_asked.append([options, reason])
	return options[-1]


func _told() -> Info:
	return get_signal_parameters(EventBus, "info_told")[0]


## Lamplighter-style info: how many evil among seat 2 and its two neighbours (seats 1 and 3).
func _evil_count() -> CountInfo:
	var among: Array[PlayerState] = [_players[1], _players[2], _players[3]]
	return CountInfo.measure(_players[0], AlignmentReveal.new(true), among)


func test_it_tell_01_rule_50_healthy_player_gets_the_truth() -> void:
	var info := _evil_count()
	GameManager.tell(info)
	assert_eq(_asked.size(), 0, "the Storyteller is not asked")
	assert_same(_told(), info)


func test_it_tell_02_rule_50_hexed_player_gets_the_storytellers_pick() -> void:
	GameManager.add_status(_players[0], Statuses.POISONED)
	var info := _evil_count()
	GameManager.tell(info)

	assert_eq(_asked.size(), 1)
	var options: Array = _asked[0][0]
	assert_eq(_asked[0][1], ChoiceReasons.IMPAIRED_INFO)
	assert_same(options[0], info, "the truth is always an option")
	assert_gt(options.size(), 1, "and so is at least one false version")
	assert_same(_told(), options[-1], "the Storyteller's pick is what the player is told")


func test_it_tell_03_false_counts_stay_in_range() -> void:
	var info := _evil_count()
	assert_eq(info.count, 1, "precondition: one evil among the three")
	var counts := info.false_versions().map(func(i: Info) -> int: return (i as CountInfo).count)
	counts.sort()
	assert_eq(counts, [0, 2, 3], "every other count from 0 to 3, never the true one")
