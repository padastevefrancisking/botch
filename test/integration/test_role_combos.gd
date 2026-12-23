extends GutTest
## IT-COMBO: roles that change what happens to each other over several nights and days. Uses the
## real abilities, following the examples on the BotC wiki. See IT-REG for the Recluse and Spy.


func before_each() -> void:
	watch_signals(EventBus)


func after_each() -> void:
	GameManager.reset()


## The player in [param seat] picks [param targets], by seat, and uses their ability. Returns what
## they were told, or null if nothing.
func _act(seat: int, targets: Array = []) -> Info:
	var picked: Array[PlayerState] = []
	for t: int in targets:
		picked.append(GameManager.players[t])

	var before: int = get_signal_emit_count(EventBus, "info_told")
	GameManager.players[seat].ability.act(picked)
	if get_signal_emit_count(EventBus, "info_told") == before:
		return null
	return get_signal_parameters(EventBus, "info_told")[0]


func _start_night() -> void:
	GameManager.start_night()
	GameManager.set_phase(Phases.NIGHT)


func _start_day() -> void:
	GameManager.end_night()
	GameManager.set_phase(Phases.DISCUSSION)


func test_it_combo_01_fortune_teller_finds_the_new_imp() -> void:
	var players := TroubleBrewing.start(
		[Roles.FORTUNE_TELLER, Roles.SCARLET_WOMAN, Roles.IMP, Roles.CHEF, Roles.SAINT, Roles.MONK]
	)
	assert_false((_act(0, [1, 3]) as YesNoInfo).yes)

	GameManager.execute(players[2])
	assert_true((_act(0, [1, 3]) as YesNoInfo).yes, "the Scarlet Woman is the Imp now")
	assert_true((_act(0, [2, 3]) as YesNoInfo).yes, "and the dead Imp still counts")


func test_it_combo_02_undertaker_learns_the_imp_though_the_game_goes_on() -> void:
	var players := TroubleBrewing.start(
		[Roles.UNDERTAKER, Roles.SCARLET_WOMAN, Roles.IMP, Roles.CHEF, Roles.SAINT]
	)
	GameManager.execute(players[2])
	assert_eq(GameManager.winner, Winners.NONE)
	assert_eq(_act(0).reveal.id(), Roles.IMP)


func test_it_combo_03_the_red_herring_is_not_the_demon_to_the_slayer() -> void:
	var players := TroubleBrewing.start(
		[Roles.SLAYER, Roles.CHEF, Roles.FORTUNE_TELLER, Roles.IMP, Roles.POISONER]
	)
	GameManager.add_status(players[1], Statuses.RED_HERRING)
	GameManager.set_phase(Phases.DISCUSSION)
	_act(0, [1])
	assert_true(players[1].alive)


func test_it_combo_04_empath_reads_the_neighbours_left_after_the_attack() -> void:
	# The Soldier is executed, then the Imp kills the Monk before the Empath wakes
	var players := (
		TroubleBrewing
		. start(
			[
				Roles.EMPATH,
				Roles.SOLDIER,
				Roles.LIBRARIAN,
				Roles.IMP,
				Roles.CHEF,
				Roles.POISONER,
				Roles.MONK,
			]
		)
	)
	assert_eq((_act(0) as CountInfo).count, 0)

	GameManager.execute(players[1])
	_start_night()
	_act(3, [6])
	var info := _act(0) as CountInfo
	assert_eq(TestFixtures.seats(info.among), [2, 5])
	assert_eq(info.count, 1)


func test_it_combo_05_last_three_with_two_evil_is_always_two() -> void:
	for seat: int in 3:
		var ids: Array[StringName] = [Roles.IMP, Roles.BARON]
		ids.insert(seat, Roles.EMPATH)
		TroubleBrewing.start(ids)
		assert_eq((_act(seat) as CountInfo).count, 2, "Empath in seat %d" % seat)


func test_it_combo_06_protected_mayor_is_not_redirected() -> void:
	var players := TroubleBrewing.start(
		[Roles.MAYOR, Roles.MONK, Roles.IMP, Roles.CHEF, Roles.POISONER]
	)
	TroubleBrewing.answer({ChoiceReasons.MAYOR_REDIRECT: [players[3]]})
	_start_night()
	_act(1, [0])
	_act(2, [0])
	assert_signal_not_emitted(EventBus, "player_died")


func test_it_combo_07_redirected_death_sets_up_the_mayors_win() -> void:
	var players := TroubleBrewing.start([Roles.MAYOR, Roles.IMP, Roles.RAVENKEEPER, Roles.CHEF])
	TroubleBrewing.answer({ChoiceReasons.MAYOR_REDIRECT: [players[2]]})
	_start_night()
	_act(1, [0])
	assert_eq(GameManager.winner, Winners.NONE, "3 are alive, but it's still night")

	_start_day()
	GameManager.check_win(DayEndContext.new(false))
	assert_eq(GameManager.winner, Winners.GOOD)


func test_it_combo_08_executed_mayor_cannot_pass_the_death_on() -> void:
	var players := TroubleBrewing.start(
		[Roles.MAYOR, Roles.IMP, Roles.CHEF, Roles.MONK, Roles.POISONER]
	)
	TroubleBrewing.answer({ChoiceReasons.MAYOR_REDIRECT: [players[2]]})
	GameManager.execute(players[0])
	assert_false(players[0].alive)
	assert_true(players[2].alive)


func test_it_combo_09_drunk_mayor_cannot_pass_the_death_on() -> void:
	var players := TroubleBrewing.start(
		[Roles.DRUNK, Roles.IMP, Roles.CHEF, Roles.MONK, Roles.POISONER]
	)
	(players[0].ability as DrunkAbility).believe(GameManager.script_role(Roles.MAYOR))
	TroubleBrewing.answer({ChoiceReasons.MAYOR_REDIRECT: [players[2]]})
	_start_night()
	_act(1, [0])
	assert_false(players[0].alive)
	assert_true(players[2].alive)


func test_it_combo_10_drunk_undertaker_can_learn_the_wrong_character() -> void:
	var players := TroubleBrewing.start(
		[Roles.DRUNK, Roles.FORTUNE_TELLER, Roles.IMP, Roles.POISONER, Roles.CHEF]
	)
	(players[0].ability as DrunkAbility).believe(GameManager.script_role(Roles.UNDERTAKER))
	GameManager.form_filler = func(form: IdentityForm) -> void:
		form.pick(players[1], RoleReveal.new(Roles.DRUNK))
	GameManager.execute(players[1])
	assert_eq(_act(0).reveal.id(), Roles.DRUNK, "the executed player was the Fortune Teller")


func test_it_combo_11_saint_is_healthy_again_once_the_poisoner_is_the_imp() -> void:
	var players := TroubleBrewing.start(
		[Roles.SAINT, Roles.POISONER, Roles.IMP, Roles.CHEF, Roles.MONK]
	)
	_start_night()
	_act(1, [0])
	_act(2, [2])
	assert_eq(players[1].role.id, Roles.IMP)

	_start_day()
	GameManager.execute(players[0])
	assert_eq(GameManager.winner, Winners.EVIL)


func test_it_combo_12_poisoned_townsfolk_still_dies_to_the_virgin() -> void:
	var players := TroubleBrewing.start(
		[Roles.VIRGIN, Roles.CHEF, Roles.IMP, Roles.POISONER, Roles.MONK]
	)
	GameManager.add_status(players[1], Statuses.POISONED)
	EventBus.player_nominated.emit(players[0].id, players[1].id)
	assert_false(players[1].alive, "poison doesn't change their team")


func test_it_combo_13_virgins_execution_can_win_the_game_for_evil() -> void:
	var players := TroubleBrewing.start([Roles.VIRGIN, Roles.CHEF, Roles.IMP])
	EventBus.player_nominated.emit(players[0].id, players[1].id)
	assert_eq(GameManager.winner, Winners.EVIL, "only 2 are left")


func test_it_combo_14_imp_passing_the_role_with_three_alive_wins_for_evil() -> void:
	var players := TroubleBrewing.start([Roles.IMP, Roles.POISONER, Roles.CHEF])
	_start_night()
	_act(0, [0])
	assert_eq(players[1].role.id, Roles.IMP)
	assert_eq(GameManager.winner, Winners.EVIL, "the new Imp and one other are left")


func test_it_combo_15_the_role_can_be_passed_on_more_than_once() -> void:
	var players := TroubleBrewing.start(
		[Roles.IMP, Roles.SCARLET_WOMAN, Roles.BARON, Roles.CHEF, Roles.MONK, Roles.SAINT]
	)
	_start_night()
	_act(0, [0])
	assert_eq(players[1].role.id, Roles.IMP)

	_start_day()
	_start_night()
	_act(1, [1])
	assert_eq(players[2].role.id, Roles.IMP, "the only Minion left")
	assert_eq(GameManager.winner, Winners.NONE)

	_start_day()
	GameManager.execute(players[2])
	assert_eq(GameManager.winner, Winners.GOOD, "nobody is left to take over")


func test_it_combo_16_dead_slayer_cannot_shoot() -> void:
	var players := TroubleBrewing.start(
		[Roles.SLAYER, Roles.IMP, Roles.CHEF, Roles.MONK, Roles.POISONER]
	)
	players[0].alive = false
	GameManager.set_phase(Phases.DISCUSSION)
	_act(0, [1])
	assert_true(players[1].alive)


func test_it_combo_17_shooting_the_dead_imp_changes_nothing_but_spends_the_shot() -> void:
	var players := TroubleBrewing.start(
		[Roles.SLAYER, Roles.IMP, Roles.SCARLET_WOMAN, Roles.CHEF, Roles.MONK]
	)
	GameManager.execute(players[1])
	GameManager.set_phase(Phases.DISCUSSION)
	assert_true(players[0].ability.can_target(players[1]))
	_act(0, [1])
	assert_signal_emit_count(EventBus, "player_died", 1, "only the execution")

	_act(0, [2])
	assert_true(players[2].alive, "the new Imp, but there's no shot left")


func test_it_combo_18_the_first_win_stands() -> void:
	var players := TroubleBrewing.start(
		[Roles.SAINT, Roles.IMP, Roles.CHEF, Roles.MONK, Roles.POISONER]
	)
	GameManager.execute(players[0])
	GameManager.kill(players[1], null, DeathCauses.SLAYER)
	assert_eq(GameManager.winner, Winners.EVIL)
	assert_signal_emit_count(EventBus, "game_over", 1)
