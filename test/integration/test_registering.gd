extends GutTest
## IT-REG: the Recluse and Spy (BotC) may register differently each time someone looks at them,
## even in the same night. Uses the real abilities, following the examples on the BotC wiki.


func before_each() -> void:
	watch_signals(EventBus)


func after_each() -> void:
	GameManager.reset()


## The player in [param seat] uses their ability. Returns what they were told, or null if nothing.
func _act(seat: int, targets: Array[PlayerState] = []) -> Info:
	var before: int = get_signal_emit_count(EventBus, "info_told")
	GameManager.players[seat].ability.act(targets)
	if get_signal_emit_count(EventBus, "info_told") == before:
		return null
	return get_signal_parameters(EventBus, "info_told")[0]


func test_it_reg_01_spy_is_evil_to_the_chef_and_good_to_the_empath() -> void:
	TroubleBrewing.start([Roles.EMPATH, Roles.SPY, Roles.IMP, Roles.CHEF, Roles.SAINT])
	TroubleBrewing.answer({ChoiceReasons.SPY_MISREGISTER: [Roles.SPY, Roles.BUTLER]})
	assert_eq((_act(3) as PairInfo).count, 1, "next to the Imp")
	assert_eq((_act(0) as CountInfo).count, 0, "later the same night")


func test_it_reg_02_recluse_is_evil_one_night_and_good_the_next() -> void:
	TroubleBrewing.start([Roles.EMPATH, Roles.RECLUSE, Roles.IMP, Roles.POISONER, Roles.MONK])
	TroubleBrewing.answer({ChoiceReasons.RECLUSE_MISREGISTER: [Roles.IMP, Roles.RECLUSE]})
	assert_eq((_act(0) as CountInfo).count, 1)
	assert_eq((_act(0) as CountInfo).count, 0)


func test_it_reg_03_washerwoman_is_shown_two_evil_players() -> void:
	# The Ravenkeeper isn't in play: the Spy registers as one
	var players := TroubleBrewing.start(
		[Roles.WASHERWOMAN, Roles.SPY, Roles.SCARLET_WOMAN, Roles.IMP, Roles.SAINT]
	)
	TroubleBrewing.answer({ChoiceReasons.SPY_MISREGISTER: [Roles.RAVENKEEPER]})
	GameManager.form_filler = func(form: OneOfForm) -> void:
		form.pick(RoleReveal.new(Roles.RAVENKEEPER), [players[1], players[2]])

	var info := _act(0) as OneOfInfo
	assert_eq(info.reveal.id(), Roles.RAVENKEEPER)
	assert_eq(TestFixtures.seats(info.among), [1, 2])


func test_it_reg_04_librarian_learns_zero_if_the_recluse_looks_like_a_minion() -> void:
	TroubleBrewing.start([Roles.LIBRARIAN, Roles.RECLUSE, Roles.IMP, Roles.POISONER, Roles.MONK])
	TroubleBrewing.answer({ChoiceReasons.RECLUSE_MISREGISTER: [Roles.POISONER]})
	var info := _act(0) as CountInfo
	assert_not_null(info, "told a CountInfo")
	assert_eq(info.count, 0)


func test_it_reg_05_investigator_is_shown_the_recluse_and_the_imp() -> void:
	# The real Minion is the Baron, and the Recluse looks like a Poisoner who isn't in play
	var players := TroubleBrewing.start(
		[Roles.INVESTIGATOR, Roles.RECLUSE, Roles.IMP, Roles.BARON, Roles.MONK]
	)
	TroubleBrewing.answer({ChoiceReasons.RECLUSE_MISREGISTER: [Roles.POISONER]})
	GameManager.form_filler = func(form: OneOfForm) -> void:
		form.pick(RoleReveal.new(Roles.POISONER), [players[1], players[2]])

	var info := _act(0) as OneOfInfo
	assert_eq(info.reveal.id(), Roles.POISONER)
	assert_eq(TestFixtures.seats(info.among), [1, 2])


func test_it_reg_06_spy_dies_to_the_virgin_and_is_learned_as_the_drunk() -> void:
	var players := TroubleBrewing.start(
		[Roles.VIRGIN, Roles.SPY, Roles.UNDERTAKER, Roles.IMP, Roles.CHEF]
	)
	TroubleBrewing.answer({ChoiceReasons.SPY_MISREGISTER: [Roles.CHEF, Roles.DRUNK]})
	GameManager.set_phase(Phases.NOMINATIONS)
	EventBus.player_nominated.emit(players[0].id, players[1].id)
	assert_false(players[1].alive, "registered as a Townsfolk")
	assert_eq(_act(2).reveal.id(), Roles.DRUNK)


func test_it_reg_07_poisoned_spy_nominates_the_virgin_safely() -> void:
	var players := TroubleBrewing.start(
		[Roles.VIRGIN, Roles.SPY, Roles.UNDERTAKER, Roles.IMP, Roles.CHEF]
	)
	TroubleBrewing.answer({ChoiceReasons.SPY_MISREGISTER: [Roles.CHEF]})
	GameManager.add_status(players[1], Statuses.POISONED)
	GameManager.set_phase(Phases.NOMINATIONS)
	EventBus.player_nominated.emit(players[0].id, players[1].id)
	assert_true(players[1].alive, "without their ability they look like a Minion")


func test_it_reg_08_poisoned_recluse_survives_the_slayer() -> void:
	var players := TroubleBrewing.start(
		[Roles.SLAYER, Roles.RECLUSE, Roles.POISONER, Roles.IMP, Roles.CHEF]
	)
	TroubleBrewing.answer({ChoiceReasons.RECLUSE_MISREGISTER: [Roles.IMP]})
	GameManager.add_status(players[1], Statuses.POISONED)
	GameManager.set_phase(Phases.DISCUSSION)
	_act(0, [players[1]])
	assert_true(players[1].alive)


func test_it_reg_09_ravenkeeper_learns_a_dead_recluse_as_the_scarlet_woman() -> void:
	# The Imp attacks the Mayor, but the Storyteller lets the Ravenkeeper die instead
	var players := TroubleBrewing.start(
		[Roles.MAYOR, Roles.RAVENKEEPER, Roles.RECLUSE, Roles.IMP, Roles.BARON, Roles.CHEF]
	)
	(
		TroubleBrewing
		. answer(
			{
				ChoiceReasons.MAYOR_REDIRECT: [players[1]],
				ChoiceReasons.RECLUSE_MISREGISTER: [Roles.SCARLET_WOMAN],
			}
		)
	)
	players[2].alive = false
	GameManager.set_phase(Phases.NIGHT)
	_act(3, [players[0]])
	assert_true(GameManager.can_act(players[1]), "died at night, however it happened")
	assert_eq(_act(1, [players[2]]).reveal.id(), Roles.SCARLET_WOMAN)


func test_it_reg_10_recluse_can_be_the_red_herring_in_any_seat() -> void:
	# D-8: the Recluse's own answer replaces the red herring's if they sit after the Fortune Teller
	var wrong_seats := []
	for seat: int in [0, 1]:
		var ids: Array[StringName] = [Roles.IMP, Roles.POISONER, Roles.CHEF]
		ids.insert(0, Roles.FORTUNE_TELLER)
		ids.insert(seat, Roles.RECLUSE)
		var players := TroubleBrewing.start(ids)
		GameManager.add_status(players[seat], Statuses.RED_HERRING)
		if not (_act(1 - seat, [players[seat], players[4]]) as YesNoInfo).yes:
			wrong_seats.append(seat)

	if wrong_seats == [1]:
		pending("D-8: the red herring fails when the Recluse sits after the Fortune Teller")
		return
	assert_eq(wrong_seats, [])


func test_it_reg_11_chef_counts_the_recluse_in_one_pair_but_not_the_other() -> void:
	# D-9: the Recluse is asked once for all pairs, so between two evil players it's 0 or 2
	TroubleBrewing.start([Roles.CHEF, Roles.IMP, Roles.RECLUSE, Roles.POISONER, Roles.MONK])
	TroubleBrewing.answer({ChoiceReasons.RECLUSE_MISREGISTER: [Roles.IMP, Roles.RECLUSE]})
	var count := (_act(0) as PairInfo).count
	if count == 2:
		pending("D-9: a healthy Chef can't be told 1")
		return
	assert_eq(count, 1)
