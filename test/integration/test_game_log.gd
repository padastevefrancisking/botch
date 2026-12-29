extends GutTest
## IT-LOG: what the game log writes down, and who may see it (ST-10).
## Seats: 0 Imp, 1 Poisoner, 2 Monk, 3 Slayer, 4 Chef, 5 Recluse, 6 Saint, 7 Drunk.

const IMP := 0
const POISONER := 1
const MONK := 2
const SLAYER := 3
const CHEF := 4
const RECLUSE := 5
const SAINT := 6
const DRUNK := 7

var _players: Array[PlayerState]


func before_each() -> void:
	_players = (
		TroubleBrewing
		. start(
			[
				Roles.IMP,
				Roles.POISONER,
				Roles.MONK,
				Roles.SLAYER,
				Roles.CHEF,
				Roles.RECLUSE,
				Roles.SAINT,
				Roles.DRUNK,
			]
		)
	)


func after_each() -> void:
	GameManager.reset()


func _go_to(phase: StringName) -> void:
	for i in 10:
		if GameManager.phase == phase:
			return
		GameManager.next_phase()
	fail_test("never reached %s" % phase)


## Goes to the second night and wakes everyone. [param picks] is the seat each role picks, by seat.
func _play_second_night(picks: Dictionary) -> void:
	_go_to(Phases.NOMINATIONS)
	_go_to(Phases.NIGHT)
	GameManager.night.wake_next()
	while GameManager.night.current != null:
		var targets: Array[PlayerState] = []
		if picks.has(GameManager.night.current.seat_no):
			targets.append(_players[picks[GameManager.night.current.seat_no]])
		GameManager.night.act(targets)
		GameManager.night.wake_next()


## The data of each entry of [param kind] in [param entries], in order.
func _of(kind: StringName, entries: Array[LogEntry]) -> Array:
	return (
		entries
		. filter(func(e: LogEntry) -> bool: return e.kind == kind)
		. map(func(e: LogEntry) -> Dictionary: return e.data)
	)


func _seen(kind: StringName) -> Array:
	return _of(kind, GameManager.game_log.for_players())


func _kinds(entries: Array[LogEntry]) -> Array:
	return entries.map(func(e: LogEntry) -> StringName: return e.kind)


func test_it_log_01_rule_12_night_deaths_stay_secret_until_dawn() -> void:
	_play_second_night({POISONER: CHEF, MONK: SLAYER, IMP: CHEF})
	assert_false(_players[CHEF].alive)
	assert_eq(_seen(LogKinds.DIED), [])

	GameManager.next_phase()
	assert_eq(_seen(LogKinds.NIGHT_DEATHS), [{"players": []}, {"players": [&"p4"]}])
	assert_eq(_seen(LogKinds.DIED), [], "still not how they died")


func test_it_log_02_players_see_no_secrets_until_every_role_is_revealed() -> void:
	_play_second_night({POISONER: CHEF, MONK: SLAYER, IMP: SLAYER})
	var public := [LogKinds.PHASE, LogKinds.NIGHT_DEATHS]
	for kind: StringName in _kinds(GameManager.game_log.for_players()):
		assert_has(public, kind)

	GameManager.declare_winner(Winners.GOOD)
	for player in GameManager.players:
		var kinds_so_far := _kinds(GameManager.game_log.for_players())
		assert_does_not_have(kinds_so_far, LogKinds.GRIMOIRE)
		GameManager.reveal_role(player)
	var kinds := _kinds(GameManager.game_log.for_players())
	for kind in [LogKinds.GRIMOIRE, LogKinds.PICKED, LogKinds.ATTACK_BLOCKED, LogKinds.TOLD]:
		assert_has(kinds, kind)


func test_it_log_03_rule_27_votes_show_the_hands_that_counted() -> void:
	_go_to(Phases.NOMINATIONS)
	GameManager.day.nominate(_players[CHEF], _players[MONK])
	for seat in [CHEF, SLAYER, IMP]:
		GameManager.day.raise_hand(_players[seat])
	GameManager.depart(_players[SLAYER])
	GameManager.next_phase()
	assert_eq(_seen(LogKinds.VOTED), [{"player": &"p2", "voters": [&"p4", &"p0"], "count": 2}])


func test_it_log_10_rule_25_a_tie_says_who_is_saved() -> void:
	_go_to(Phases.NOMINATIONS)
	_vote(CHEF, IMP, 4)
	_vote(IMP, CHEF, 4)
	# Whoever left was no longer about to be executed
	_vote(MONK, SLAYER, 5)
	GameManager.depart(_players[SLAYER])
	_vote(POISONER, MONK, 5)
	var saved := _seen(LogKinds.VOTED).map(
		func(data: Dictionary) -> StringName: return data.get("tied_with", &"")
	)
	assert_eq(saved, [&"", &"p0", &"", &""])


## Hands go up from the last seat on, so that the Slayer never votes.
func _vote(nominator: int, nominee: int, count: int) -> void:
	GameManager.day.nominate(_players[nominator], _players[nominee])
	for seat: int in [DRUNK, SAINT, RECLUSE, CHEF, MONK].slice(0, count):
		GameManager.day.raise_hand(_players[seat])
	GameManager.next_phase()


func test_it_log_04_failed_shot_looks_like_a_bluff() -> void:
	_go_to(Phases.TALKS)
	var before := GameManager.game_log.for_players().size()
	GameManager.claim_day_ability(_players[SLAYER], _players[RECLUSE])
	GameManager.claim_day_ability(_players[CHEF], _players[RECLUSE])
	var shots := GameManager.game_log.for_players().slice(before)
	assert_eq(_kinds(shots), [LogKinds.CLAIMED, LogKinds.CLAIMED])
	assert_eq(
		_of(LogKinds.CHOSEN, GameManager.game_log.entries).back(),
		{"reason": ChoiceReasons.RECLUSE_MISREGISTER, "choice": Roles.RECLUSE},
		"only the Storyteller knows it was a real shot"
	)


func test_it_log_05_poisoned_pick_is_written_down() -> void:
	_play_second_night({POISONER: MONK, MONK: CHEF, IMP: CHEF})
	var log_entries := GameManager.game_log.entries
	assert_has(_of(LogKinds.PICKED, log_entries), {"player": &"p2", "targets": [&"p4"]})
	assert_eq(_of(LogKinds.ATTACK_BLOCKED, log_entries), [], "the protection didn't work")
	assert_eq(_of(LogKinds.DIED, log_entries), [{"player": &"p4", "cause": DeathCauses.DEMON}])


func test_it_log_06_starting_roles_include_what_the_drunk_believes() -> void:
	TroubleBrewing.answer({ChoiceReasons.DRUNK_FAKE_ROLE: [Roles.EMPATH]})
	GameManager.next_phase()
	var pages: Array = _of(LogKinds.GRIMOIRE, GameManager.game_log.entries)[0]["entries"]
	assert_eq(pages[DRUNK]["role_id"], Roles.DRUNK)
	assert_eq(pages[DRUNK]["believed_id"], Roles.EMPATH)


func test_it_log_07_execution_that_ends_the_game_is_in_order() -> void:
	_go_to(Phases.NOMINATIONS)
	GameManager.day.on_block = _players[SAINT]
	GameManager.next_phase()
	var last := _kinds(GameManager.game_log.entries).slice(-4)
	assert_eq(last, [LogKinds.PHASE, LogKinds.EXECUTED, LogKinds.DIED, LogKinds.GAME_OVER] as Array)


func test_it_log_08_rule_41_winner_is_declared_once() -> void:
	_go_to(Phases.TALKS)
	GameManager.declare_winner(Winners.GOOD)
	GameManager.declare_winner(Winners.EVIL)
	assert_eq(GameManager.winner, Winners.GOOD)
	assert_eq(_seen(LogKinds.WINNER_DECLARED), [{"winner": Winners.GOOD}])
	assert_eq(_seen(LogKinds.GAME_OVER), [{"winner": Winners.GOOD}])


func test_it_log_09_new_game_starts_an_empty_log() -> void:
	GameManager.next_phase()
	var last_game := GameManager.game_log.entries
	GameManager.reset()
	assert_eq(GameManager.game_log.entries, [])
	assert_gt(last_game.size(), 0, "a screen still showing the last game keeps it")
