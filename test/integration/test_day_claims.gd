extends GutTest
## IT-CLAIM: claiming to be the Slayer by day (BotC). Anyone may, so a claim alone proves nothing.
## Seats: 0 Slayer, 1 Monk, 2 Drunk who thinks they are the Slayer, 3 Chef, 4 Empath, 5 Imp.

var _players: Array[PlayerState]


func before_each() -> void:
	_players = TroubleBrewing.start(
		[Roles.SLAYER, Roles.MONK, Roles.DRUNK, Roles.CHEF, Roles.EMPATH, Roles.IMP]
	)
	(_players[2].ability as DrunkAbility).believe(_players[0].role)
	GameManager.end_night()
	GameManager.set_phase(Phases.NOMINATIONS)
	watch_signals(EventBus)


func after_each() -> void:
	GameManager.reset()


func _claim(by: int, target: int) -> void:
	GameManager.claim_day_ability(_players[by], _players[target])


func test_it_claim_01_slayer_shoots_the_imp() -> void:
	_claim(0, 5)
	assert_signal_emitted_with_parameters(EventBus, "day_ability_claimed", [&"p0", &"p5"])
	assert_false(_players[5].alive)
	assert_eq(GameManager.winner, Winners.GOOD)


func test_it_claim_02_failed_shots_and_bluffs_look_the_same() -> void:
	_claim(0, 3)
	_claim(1, 5)
	_claim(2, 5)
	assert_signal_emit_count(EventBus, "day_ability_claimed", 3)
	assert_signal_not_emitted(EventBus, "player_died")
	assert_false(_players[5].has_status(Statuses.PROTECTED), "the Monk's own ability isn't used")


func test_it_claim_03_second_claim_is_announced_but_does_nothing() -> void:
	_claim(0, 3)
	_claim(0, 5)
	assert_signal_emit_count(EventBus, "day_ability_claimed", 2)
	assert_true(_players[5].alive, "the shot was spent on the Chef")


func test_it_claim_04_refused_claims_keep_the_shot() -> void:
	GameManager.set_phase(Phases.NIGHT)
	_claim(0, 5)
	GameManager.set_phase(Phases.NOMINATIONS)
	_players[3].departed = true
	_claim(0, 3)
	_players[1].alive = false
	_claim(1, 5)
	assert_signal_not_emitted(EventBus, "day_ability_claimed")

	_claim(0, 5)
	assert_false(_players[5].alive)


func test_it_claim_05_winning_shot_during_a_vote_ends_the_game() -> void:
	GameManager.day.nominate(_players[3], _players[4])
	_claim(0, 5)
	GameManager.day.close_vote()
	assert_eq(GameManager.phase, Phases.GAME_OVER)


func test_it_claim_06_rule_62_poisoned_slayer_spends_the_shot() -> void:
	GameManager.add_status(_players[0], Statuses.POISONED)
	_claim(0, 5)
	GameManager.remove_status(_players[0], Statuses.POISONED)
	_claim(0, 5)
	assert_signal_emit_count(EventBus, "day_ability_claimed", 2)
	assert_true(_players[5].alive)
