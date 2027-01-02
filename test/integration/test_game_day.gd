# gdlint:disable=max-public-methods
extends GutTest
## IT-DAY-UI, IT-END-UI: the day and the end, played with the buttons on each person's screen. Side
## 0 is the host and the Storyteller.

const HOST := OnlineTable.HOST
const IMP := 1
const POISONER := 2
const VIRGIN := 3
const SLAYER := 4
const CHEF := 5
const BUTLER := 6
const SPECTATOR := 7
const ROLE_IDS := [Roles.IMP, Roles.POISONER, Roles.VIRGIN, Roles.SLAYER, Roles.CHEF, Roles.BUTLER]
const EVERYONE := [IMP, POISONER, VIRGIN, SLAYER, CHEF, BUTLER]

var _table: OnlineTable
var _play: GameWindows


func before_each() -> void:
	_table = add_child_autofree(OnlineTable.new())
	_play = add_child_autofree(GameWindows.new())
	_play.table = _table


func after_each() -> void:
	await _table.close()


func test_it_day_ui_01_rule_20_21_who_may_nominate_and_vote() -> void:
	await _start(EVERYONE)
	await _kill_at_night(CHEF)
	assert_eq(_text(IMP), "P5 died last night.")
	assert_eq(_play.seen_buttons(IMP), ["Claim Slayer"])
	assert_eq(_play.seen_buttons(CHEF), [], "the dead can't claim")

	await _play.next_until(Phases.NOMINATIONS)
	assert_eq(_text(IMP), "3 votes are needed to execute someone.")
	assert_eq(_play.seen_buttons(IMP), ["Nominate", "Claim Slayer"])
	assert_eq(_play.seen_buttons(CHEF), [], "nor nominate")
	assert_true(await _play.nominate(IMP, CHEF), "but be nominated")
	assert_eq(_text(IMP), "P1 nominates P5. Wait for the Storyteller.")
	assert_eq(_text(BUTLER), "P1 nominates P5.")
	assert_eq(_play.seen_buttons(BUTLER), [], "one at a time")
	await _play.agree()

	assert_eq(_text(BUTLER), "P1 nominated P5.\n0 votes for P5, 3 needed.")
	assert_eq(_play.seen_buttons(BUTLER), ["Raise hand", "Claim Slayer"])
	assert_eq(_play.seen_buttons(CHEF), ["Use last vote"])
	await _play.press(_play.actions(BUTLER).hand_button)
	await _play.press(_play.actions(CHEF).hand_button)
	assert_eq(_text(IMP), "P1 nominated P5.\n2 votes for P5, 3 needed.")
	assert_eq(_play.seen_buttons(CHEF), ["Lower hand"])
	await _play.press(_play.actions(BUTLER).hand_button)
	assert_eq(_text(IMP), "P1 nominated P5.\n1 vote for P5, 3 needed.")
	await _play.next()
	assert_eq(_text(IMP), "P5 got 1 vote.\n3 votes are needed to execute someone.")
	assert_eq(_play.seen_buttons(IMP), ["Claim Slayer"], "once a day")

	# Someone who was nominated can't be clicked anymore
	await _play.press(_play.actions(BUTLER).nominate_button)
	assert_true(_play.game(BUTLER).list.token(_table.id(CHEF)).disabled)
	assert_false(await _play.click(BUTLER, CHEF))
	await _play.click(BUTLER, POISONER)
	await _play.press(_play.actions(BUTLER).choose_button)
	assert_eq(_play.game(BUTLER).confirm.question.text, "Nominate P2?")
	await _play.sure(BUTLER)
	await _play.agree()
	assert_eq(_play.seen_buttons(CHEF), [], "their last vote is used")


func test_it_day_ui_02_rule_24_25_on_the_block() -> void:
	await _start(EVERYONE)
	await _play.next_until(Phases.NOMINATIONS)
	assert_eq(_play.teller().next_button.text, "End the day")
	await _play.vote(IMP, CHEF, [IMP, POISONER, SLAYER])
	var text := "P5 got 3 votes.\nP5 will be executed, unless someone else gets 3 votes."
	for side: int in [IMP, CHEF]:
		assert_eq(_text(side), text)
	assert_eq(_play.teller().prompt.text, text)
	assert_eq(_play.teller().next_button.text, "Execute P5")

	# A tie saves them, and now 4 are needed
	await _play.vote(CHEF, IMP, [CHEF, VIRGIN, SLAYER])
	text = (
		"P1 got 3 votes, a tie with P5. Nobody is on the block now."
		+ "\n4 votes are needed to execute someone."
	)
	assert_eq(_text(IMP), text)
	assert_eq(_play.teller().prompt.text, text)
	assert_eq(_play.teller().next_button.text, "End the day")
	await _play.next()
	assert_eq(_table.view(IMP).phase(), Phases.DUSK)
	assert_eq(_text(IMP), "Nobody was executed.")
	assert_true(_table.player(CHEF).alive)


func test_it_day_ui_03_rule_26_execution() -> void:
	await _start([IMP, POISONER, SLAYER, CHEF])
	await _play.next_until(Phases.NOMINATIONS)
	await _play.vote(IMP, CHEF, [IMP, POISONER, SLAYER])
	await _play.next()
	assert_eq(_table.view(IMP).phase(), Phases.EXECUTION)
	assert_eq(_text(IMP), "P5 was executed.")
	assert_eq(_play.teller().next_button.text, "Go to dusk")
	await _play.next()
	assert_eq(_text(CHEF), "P5 was executed.")
	assert_eq(_play.seen_buttons(IMP), [])


func test_it_day_ui_04_the_virgin() -> void:
	await _start([CHEF, SLAYER])
	await _play.next_until(Phases.NOMINATIONS)
	await _play.nominate(CHEF, VIRGIN)
	await _play.agree()
	assert_eq(
		_text(SLAYER),
		"P5 nominated P3, and was executed at once.\nThere are no more nominations today."
	)
	assert_eq(_play.seen_buttons(SLAYER), ["Claim Slayer"])
	assert_eq(_play.teller().next_button.text, "End the day")
	assert_true(_marks(VIRGIN).has(Statuses.ABILITY_USED), "ST-01")
	await _play.next()
	assert_eq(_text(SLAYER), "P5 nominated P3, and was executed at once.")


func test_it_day_ui_05_st_12_sent_back() -> void:
	await _start([IMP, CHEF])
	await _play.next_until(Phases.NOMINATIONS)
	await _play.nominate(IMP, CHEF)
	assert_eq(_play.teller().question.action_label.text, "P1 nominates P5.")
	await _play.press(_play.teller().question.back_button)
	assert_string_starts_with(_text(IMP), "The Storyteller sent it back.\n")
	assert_false(_text(CHEF).contains("sent it back"), "only they need to know")
	await _table.drop(BUTLER)
	assert_string_starts_with(_text(IMP), "The Storyteller sent it back.\n")

	# They can try again
	assert_true(await _play.nominate(IMP, POISONER))
	assert_false(_text(IMP).contains("sent it back"))
	await _play.agree()
	assert_eq(_table.view(CHEF).phase(), Phases.VOTING)


func test_it_day_ui_06_st_14_changing_their_mind() -> void:
	await _start([IMP])
	await _play.next_until(Phases.NOMINATIONS)
	var actions := _play.actions(IMP)
	await _play.press(actions.nominate_button)
	assert_eq(actions.hint.text, "Click a player to nominate.")
	assert_true(actions.choose_button.disabled)
	await _play.click(IMP, CHEF)
	assert_eq(actions.choose_button.text, "Nominate P5")
	# Someone else drops, but their choice stays
	await _table.drop(BUTLER)
	assert_eq(actions.choose_button.text, "Nominate P5")
	await _play.press(actions.choose_button)
	await _play.press(_play.game(IMP).confirm.no_button)
	assert_true(_table.view(HOST).waiting().is_empty())
	await _play.press(actions.cancel_button)
	assert_eq(_play.seen_buttons(IMP), ["Nominate", "Claim Slayer"])
	assert_false(_play.game(IMP).list.token(_table.id(CHEF)).button_pressed)

	# The phase ends while they choose
	await _play.press(actions.nominate_button)
	await _play.next()
	assert_false(actions.visible)
	await _play.click(IMP, CHEF)
	assert_eq(_play.game(IMP).list.selection, [] as Array[StringName])


func test_it_day_ui_07_the_slayer_and_a_bluff() -> void:
	await _start([POISONER, SLAYER, CHEF])
	await _play.next_until(Phases.TALKS)
	await _play.press(_play.actions(POISONER).claim_button)
	await _play.click(POISONER, CHEF)
	await _play.press(_play.actions(POISONER).choose_button)
	var question := _play.game(POISONER).confirm.question.text
	assert_eq(question, "Claim to be the Slayer and shoot P5?")
	await _play.sure(POISONER)
	await _play.agree()
	assert_eq(_text(CHEF), "P2 claimed to be the Slayer and shot P5. Nothing happened.")
	assert_false(_marks(POISONER).has(Statuses.ABILITY_USED))

	assert_true(await _play.shoot(SLAYER, IMP))
	assert_eq(_play.teller().question.question_label.text, "This ends the game: good wins.")
	await _play.agree()
	assert_eq(_play.game(CHEF).result_label.text, "Good wins!")
	assert_true(_marks(SLAYER).has(Statuses.ABILITY_USED), "ST-01")


func test_it_day_ui_08_the_butlers_reminder() -> void:
	await _start([IMP, POISONER, BUTLER], {BUTLER: [CHEF], POISONER: [IMP]})
	await _play.next_until(Phases.NOMINATIONS)
	assert_false(_play.panel(BUTLER).reminder.visible)
	await _play.nominate(IMP, POISONER)
	await _play.agree()
	assert_eq(_play.panel(BUTLER).reminder.text, "Your Master is P5: only vote if they do.")
	assert_true(_play.panel(BUTLER).reminder.visible)
	assert_false(_play.panel(IMP).reminder.visible)
	await _play.press(_play.actions(BUTLER).hand_button)
	assert_eq(_table.view(HOST).vote()["hands"], [_table.id(BUTLER)], "it's up to them")

	# Last night's Master doesn't count anymore
	await _play.next_until(Phases.NIGHT)
	while not _table.view(HOST).to_wake().is_empty():
		await _table.send(HOST, RequestKinds.WAKE_NEXT)
	await _table.send(HOST, RequestKinds.WAKE_NEXT)
	await _play.next_until(Phases.NOMINATIONS)
	await _play.nominate(IMP, POISONER)
	await _play.agree()
	assert_eq(_table.view(BUTLER).phase(), Phases.VOTING)
	assert_false(_play.panel(BUTLER).reminder.visible)


func test_it_day_ui_09_st_16_the_storyteller_acts_for_a_player() -> void:
	await _start([CHEF])
	await _play.next_until(Phases.NOMINATIONS)
	var teller := _play.teller()
	assert_eq(teller.order.text, "Click a player for more.")
	await _play.click(HOST, CHEF)
	assert_eq(teller.person_label.text, "P5:")
	assert_eq(_play.seen_buttons(HOST), ["Nominate", "Claim Slayer"])
	await _play.press(teller.actions.nominate_button)
	assert_false(teller.next_button.visible, "one thing at a time")
	await _play.click(HOST, IMP)
	await _play.press(teller.actions.choose_button)
	assert_eq(_play.game(HOST).confirm.question.text, "Nominate P1 for P5?")
	await _play.sure(HOST)
	assert_eq(_text(CHEF), "P5 nominated P1.\n0 votes for P1, 3 needed.", "no need to confirm it")

	assert_eq(_play.seen_buttons(HOST), ["Raise hand", "Claim Slayer"], "still about P5")
	await _play.press(teller.actions.hand_button)
	assert_eq(_play.seen_buttons(CHEF), ["Lower hand", "Claim Slayer"], "they see it")
	await _play.click(HOST, SLAYER)
	await _play.press(teller.actions.hand_button)
	assert_eq(_table.view(CHEF).vote()["hands"], [_table.id(SLAYER), _table.id(CHEF)])
	await _play.next()

	# Someone who already nominated, then a claim
	await _play.click(HOST, CHEF)
	assert_eq(_play.seen_buttons(HOST), ["Claim Slayer"])
	await _play.shoot(HOST, BUTLER)
	assert_string_contains(_text(CHEF), "P5 claimed to be the Slayer and shot P6.")
	assert_false(teller.actions.is_choosing(), "it's done")
	assert_true(teller.next_button.visible)
	await _play.click(HOST, CHEF)
	assert_false(teller.person.visible, "clicking them again lets go")


func test_it_day_ui_10_net_06_marking_someone_as_gone() -> void:
	await _start([])
	await _play.next_until(Phases.DUSK)
	var teller := _play.teller()
	await _play.click(HOST, CHEF)
	assert_eq(_play.seen_buttons(HOST), [], "nothing to do at dusk")
	assert_false(teller.gone_button.visible)
	await _play.click(HOST, CHEF)
	await _table.drop(CHEF)
	await _play.click(HOST, IMP)
	assert_false(teller.gone_button.visible, "P1 is still here")
	await _play.click(HOST, CHEF)
	assert_true(await _play.press(teller.gone_button))
	assert_false(GameManager.player_by_id(_play.id(CHEF)).departed, "it asks first")
	await _play.sure(HOST)
	assert_true(GameManager.player_by_id(_play.id(CHEF)).departed)
	assert_false(teller.gone_button.visible)

	# At night too, but a pick comes first
	await _play.next()
	await _table.drop(BUTLER)
	await _play.press(teller.next_button)
	assert_true(teller.skip_button.visible)
	assert_false(teller.person.visible)
	await _play.press(teller.skip_button)
	await _play.sure(HOST)
	await _play.press(teller.skip_button)
	await _play.sure(HOST)
	await _play.click(HOST, BUTLER)
	if teller.skip_button.visible:
		await _play.press(teller.skip_button)
		await _play.sure(HOST)
		await _play.click(HOST, BUTLER)
	assert_true(await _play.press(teller.gone_button))
	await _play.sure(HOST)
	assert_true(GameManager.player_by_id(_play.id(BUTLER)).departed)


func test_it_day_ui_11_spectators_only_read() -> void:
	await _start([SPECTATOR])
	for phase: StringName in [Phases.DAWN, Phases.NOMINATIONS]:
		await _play.next_until(phase)
		assert_eq(_play.seen_buttons(SPECTATOR), [])
		assert_ne(_text(SPECTATOR), "")
	await _table.act(IMP, RequestKinds.NOMINATE, {"target": _table.id(CHEF)})
	assert_eq(_play.seen_buttons(SPECTATOR), [])
	assert_string_contains(_text(SPECTATOR), "P1 nominated P5.")


func test_it_day_ui_12_st_13_undo_during_a_vote() -> void:
	await _start([IMP])
	await _play.next_until(Phases.NOMINATIONS)
	await _play.nominate(IMP, CHEF)
	await _play.agree()
	await _play.press(_play.actions(IMP).hand_button)
	await _table.send(HOST, RequestKinds.UNDO)
	assert_string_starts_with(_text(IMP), "The Storyteller took back the last step.")
	assert_eq(_play.seen_buttons(IMP), ["Nominate", "Claim Slayer"])


func test_it_day_ui_13_a_vote_puts_the_role_card_away() -> void:
	await _start([IMP])
	await _play.next_until(Phases.NOMINATIONS)
	await _play.press(_play.game(IMP).role_button)
	assert_true(_play.game(IMP).card.visible)
	await _table.act(CHEF, RequestKinds.NOMINATE, {"target": _table.id(IMP)})
	assert_false(_play.game(IMP).card.visible)
	await _play.press(_play.game(IMP).role_button)
	await _table.send(CHEF, RequestKinds.RAISE_HAND)
	assert_true(_play.game(IMP).card.visible, "they opened it themselves")


func test_it_day_ui_14_everything_fits_on_the_screen() -> void:
	var role_ids := ROLE_IDS.duplicate()
	role_ids.append_array(
		[Roles.SPY, Roles.SCARLET_WOMAN, Roles.RECLUSE, Roles.EMPATH, Roles.MONK, Roles.MAYOR]
	)
	role_ids.append_array([Roles.SOLDIER, Roles.UNDERTAKER, Roles.RAVENKEEPER])
	await _table.open(role_ids.size())
	await _table.start_game(role_ids)
	for side: int in [HOST, IMP, BUTLER]:
		_play.open(side)
		_play.windows[side].set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		_play.windows[side].size = Vector2(640, 360)
	await _table.act(HOST, RequestKinds.WAKE_NEXT)
	await _table.next_phase(Phases.NOMINATIONS)
	await _assert_fits()
	await _table.drop(CHEF)
	await _play.click(HOST, CHEF)
	assert_true(_play.teller().gone_button.visible)
	await _assert_fits()
	await _play.press(_play.actions(HOST).nominate_button)
	await _play.click(HOST, IMP)
	await _play.press(_play.actions(IMP).nominate_button)
	await _play.click(IMP, CHEF)
	await _assert_fits()
	await _play.press(_play.actions(IMP).choose_button)
	await _play.sure(IMP)
	await _assert_fits()
	await _play.agree()
	await _play.click(HOST, CHEF)
	await _assert_fits()
	for side in range(1, 10):
		await _table.send(side, RequestKinds.RAISE_HAND)
	assert_true(await _play.shoot(IMP, BUTLER))
	await _assert_fits()
	await _play.agree()
	await _assert_fits()
	await _play.next()
	await _assert_fits()
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	await _play.click(HOST, CHEF)
	await _assert_fits()


func test_it_end_ui_01_st_15_showing_the_roles() -> void:
	await _start([IMP, SPECTATOR])
	await _play.next_until(Phases.NOMINATIONS)
	await _play.vote(IMP, IMP, [IMP])
	for side: int in [SLAYER, CHEF, VIRGIN]:
		await _table.send(side, RequestKinds.NOMINATE, {"target": _table.id(IMP)})
	await _table.act(SLAYER, RequestKinds.CLAIM, {"target": _table.id(IMP)})
	for side: int in [HOST, IMP, SPECTATOR]:
		assert_eq(_play.game(side).result_label.text, "Good wins!")
		assert_eq(_play.seen_buttons(side), [])
	assert_eq(_text(IMP), "The Storyteller is about to show the roles.")
	assert_eq(_play.teller().next_button.text, "Show all roles")

	# One by one
	await _play.click(HOST, POISONER)
	await _play.press(_play.teller().reveal_button)
	for side: int in [IMP, SPECTATOR]:
		assert_eq(_role_text(side, POISONER), "Poisoner")
		assert_eq(_role_text(side, IMP), "")
	assert_false(_play.teller().reveal_button.visible)

	# Then the rest
	await _play.press(_play.teller().next_button)
	assert_eq(_role_text(IMP, CHEF), "", "it asks first")
	await _play.sure(HOST)
	assert_eq(_role_text(IMP, CHEF), "Chef")
	assert_false(_play.panel(IMP).prompt.visible)
	assert_false(_play.teller().next_button.visible)
	assert_false(_play.teller().person.visible)


func test_it_end_ui_02_lob_08_back_to_the_lobby_and_again() -> void:
	await _start([IMP])
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	assert_eq(_play.game(IMP).result_label.text, "Evil wins!")
	assert_false(_play.game(IMP).lobby_button.visible)
	await _play.press(_play.game(HOST).lobby_button)
	assert_true(_table.host_room().is_playing, "some roles are still hidden, so it asks")
	await _play.sure(HOST)
	assert_false(_table.host_room().is_playing)

	await _table.send(HOST, RequestKinds.RANDOM_ROLES)
	await _table.send(HOST, RequestKinds.START_GAME)
	await _play.agree()
	_play.game(IMP).card.hide()
	assert_false(_play.game(IMP).result_label.visible)
	assert_eq(_text(IMP), "It's night. Everyone is asleep.")
	assert_eq(_table.view(IMP).phase(), Phases.FIRST_NIGHT)


func test_it_end_ui_03_play_13_the_role_card_makes_way() -> void:
	await _start([IMP])
	var game := _play.game(IMP)
	await _play.press(game.role_button)
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	assert_false(game.card.visible)
	assert_true(game.result_label.is_visible_in_tree(), "everyone reads who won")

	# They may still look at it again
	await _play.press(game.role_button)
	await _table.send(HOST, RequestKinds.REVEAL_ROLES, {"player": _table.id(IMP)})
	assert_true(game.card.visible)


func test_it_end_ui_04_net_13_the_role_card_when_the_storyteller_is_away() -> void:
	var teller_side := await _start_with_playing_host()
	var game := _play.open(HOST)
	await _play.press(game.role_button)
	assert_true(game.card.visible)
	await _table.drop(teller_side)
	assert_false(game.card.visible)
	assert_true(game.message.is_visible_in_tree(), "it says who everyone waits for")
	assert_true(game.lobby_button.is_visible_in_tree(), "the host can end the game")


func test_it_end_ui_05_st_14_a_double_click_does_not_say_yes() -> void:
	await _start([])
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	# The question opens over the button, so its "yes" can be under the mouse
	var confirm := _play.game(HOST).confirm
	var button := _play.teller().next_button
	var viewport: SubViewport = add_child_autofree(SubViewport.new())
	await GameWindows.double_click(viewport, _play.windows[HOST], button, confirm.yes_button)
	assert_true(confirm.visible, "they haven't read it yet")
	assert_eq(GameManager.revealed.size(), 0)


func test_it_day_ui_15_a_double_click_keeps_the_hand_up() -> void:
	await _start_with_playing_host()
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.act(IMP, RequestKinds.NOMINATE, {"target": _table.id(POISONER)})
	_play.open(HOST)
	var hand := _play.panel(HOST).actions.hand_button
	var viewport: SubViewport = add_child_autofree(SubViewport.new())
	await GameWindows.double_click(viewport, _play.windows[HOST], hand)
	assert_eq(_table.view(HOST).vote()["hands"], [_table.id(HOST)])


func test_it_day_ui_20_net_04_a_late_hand_stays_out_of_the_next_vote() -> void:
	await _start([CHEF])
	await _play.next_until(Phases.NOMINATIONS)
	await _table.act(IMP, RequestKinds.NOMINATE, {"target": _table.id(POISONER)})

	# Pressed during this vote, but the next one is open before the host hears of it
	_play.actions(CHEF).hand_button.pressed.emit()
	var host := _table.sides[HOST]
	host.request(RequestKinds.NEXT_PHASE)
	var data := {"player": _table.id(POISONER), "target": _table.id(IMP)}
	host.request(RequestKinds.NOMINATE, data)
	assert_eq(_table.view(HOST).vote()["nominee"], _table.id(IMP))
	await _table.settle()
	assert_eq(_table.view(HOST).vote()["hands"], [])

	await _play.press(_play.actions(CHEF).hand_button)
	assert_eq(_table.view(HOST).vote()["hands"], [_table.id(CHEF)], "now they mean it")


func test_it_day_ui_16_the_question_closes_with_the_phase() -> void:
	await _start([IMP])
	await _play.next_until(Phases.NOMINATIONS)
	await _play.press(_play.actions(IMP).nominate_button)
	await _play.click(IMP, CHEF)
	await _play.press(_play.actions(IMP).choose_button)
	assert_true(_play.game(IMP).confirm.visible)
	await _table.drop(BUTLER)
	assert_true(_play.game(IMP).confirm.visible, "they can still nominate")
	await _play.next()
	assert_eq(_table.view(IMP).phase(), Phases.DUSK)
	assert_false(_play.game(IMP).confirm.visible)


func test_it_day_ui_17_who_will_be_executed_after_the_last_nomination() -> void:
	await _start([CHEF])
	await _play.next_until(Phases.NOMINATIONS)
	var everyone := [IMP, POISONER, VIRGIN, SLAYER, CHEF, BUTLER]
	# The Virgin is nominated by the Imp, so nobody is executed at once
	var nominees := [VIRGIN, IMP, POISONER, SLAYER, CHEF, BUTLER]
	for i in everyone.size():
		var data := {"target": _table.id(nominees[i])}
		await _table.act(everyone[i], RequestKinds.NOMINATE, data)
		if nominees[i] == IMP:
			for side: int in [VIRGIN, SLAYER, CHEF]:
				await _table.send(side, RequestKinds.RAISE_HAND)
		await _table.send(HOST, RequestKinds.NEXT_PHASE)
	assert_eq(_play.teller().next_button.text, "Execute P1")
	var text := "P6 got 0 votes.\nP1 will be executed. There are no more nominations today."
	assert_eq(_text(CHEF), text)
	assert_eq(_play.teller().prompt.text, text)


func test_it_day_ui_18_rule_40_the_chosen_one_leaves_during_the_question() -> void:
	await _start([IMP])
	await _play.next_until(Phases.NOMINATIONS)
	await _play.press(_play.actions(IMP).nominate_button)
	await _play.click(IMP, CHEF)
	await _play.press(_play.actions(IMP).choose_button)
	assert_true(_play.game(IMP).confirm.visible)
	var gone := _table.id(CHEF)
	_table.sides[CHEF].leave_room()
	await _table.until(func() -> bool: return _table.host_room().member_by_id(gone) == null)
	await _table.settle()
	assert_false(_play.game(IMP).confirm.visible, "it would be refused")
	assert_true(_play.actions(IMP).is_choosing(), "they can choose someone else")


func test_it_day_ui_19_rule_25_ties_that_save_nobody() -> void:
	await _start([BUTLER])
	var needed := "\n%d votes are needed to execute someone."
	await _table.vote(IMP, CHEF, [IMP, SLAYER])
	await _table.vote(POISONER, SLAYER, [IMP, SLAYER])
	assert_eq(_text(BUTLER), "P4 got 2 votes." + needed % 3, "nobody was on the block")
	await _table.vote(SLAYER, IMP, [IMP, SLAYER, CHEF])
	await _table.vote(CHEF, POISONER, [IMP, SLAYER, CHEF])
	assert_string_starts_with(_text(BUTLER), "P2 got 3 votes, a tie with P1.")
	await _table.vote(BUTLER, BUTLER, [IMP, SLAYER, CHEF])
	assert_eq(_text(BUTLER), "P6 got 3 votes." + needed % 4, "the block was already empty")


func test_it_day_ui_21_play_09_the_votes_are_always_there() -> void:
	await _start([IMP, POISONER])
	await _play.next_until(Phases.NOMINATIONS)
	await _play.nominate(IMP, CHEF)
	await _play.agree()
	await _play.press(_play.actions(IMP).hand_button)
	var claims := "P2 claims to be the Slayer, and shoots P3.\n"
	assert_true(await _play.shoot(POISONER, VIRGIN))
	assert_eq(_text(IMP), claims + "1 vote for P5, 3 needed.")
	assert_eq(_text(POISONER), claims + "1 vote for P5, 3 needed. Wait for the Storyteller.")
	assert_eq(_play.teller().question.action_label.text, claims + "1 vote for P5, 3 needed.")
	await _table.send(BUTLER, RequestKinds.RAISE_HAND)
	var votes := "2 votes for P5, 3 needed."
	assert_eq(_text(IMP), claims + votes)
	assert_eq(_play.teller().question.action_label.text, claims + votes, "while it's open")

	await _play.press(_play.teller().question.back_button)
	_assert_all_read("P1 nominated P5.\n" + votes)
	assert_eq(_text(POISONER), "The Storyteller sent it back.\nP1 nominated P5.\n" + votes)
	await _play.shoot(POISONER, VIRGIN)
	await _play.agree()
	_assert_all_read("P2 claimed to be the Slayer and shot P3. Nothing happened.\n" + votes)
	await _table.send(HOST, RequestKinds.UNDO, {"number": _table.view(HOST).undo()["number"]})
	_assert_all_read("The Storyteller took back the last step.\n" + votes)

	await _leave(SLAYER)
	_assert_all_read("P4 left the game.\n" + votes)
	await _leave(CHEF)
	var cancelled := "P5 left, so the vote about them doesn't count."
	_assert_all_read(cancelled)
	await _play.shoot(POISONER, VIRGIN)
	assert_eq(_text(IMP), claims + cancelled)


func test_it_day_ui_22_st_12_the_target_leaves_while_it_waits() -> void:
	await _start([IMP])
	await _play.next_until(Phases.NOMINATIONS)
	await _play.nominate(IMP, CHEF)
	await _leave(CHEF)
	assert_eq(_text(IMP), "P5 left the game.\n3 votes are needed to execute someone.")
	assert_eq(_play.seen_buttons(IMP), ["Nominate", "Claim Slayer"], "they can try again")
	await _play.shoot(IMP, SLAYER)
	await _leave(SLAYER)
	assert_eq(_text(IMP), "P4 left the game.\n2 votes are needed to execute someone.")


## The Imp and the Storyteller both read [param text].
func _assert_all_read(text: String) -> void:
	assert_eq(_text(IMP), text)
	assert_eq(_play.teller().prompt.text, text)


## [param side] leaves the game on purpose.
func _leave(side: int) -> void:
	var gone := _table.id(side)
	_table.sides[side].leave_room()
	await _table.until(func() -> bool: return GameManager.player_by_id(gone).departed)
	await _table.settle()


## Six players in the first night, with the host as the last one. Returns who tells the story.
func _start_with_playing_host() -> int:
	var teller_side := 6
	await _table.open(teller_side)
	await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(teller_side)})
	var seats := [IMP, POISONER, VIRGIN, SLAYER, CHEF, HOST]
	for i in seats.size():
		var data := {"member": _table.id(seats[i]), "role": ROLE_IDS[i]}
		await _table.send(teller_side, RequestKinds.ASSIGN_ROLE, data)
	await _table.send(teller_side, RequestKinds.START_GAME)
	await _table.confirm_all()
	return teller_side


## Six players and a spectator, at the first dawn. Opens a window for the Storyteller and for each
## of [param sides].
func _start(sides: Array, picks := {}) -> void:
	await _table.open(ROLE_IDS.size())
	await _table.start_game(ROLE_IDS)
	await _table.join("Watcher")
	_play.open(HOST)
	for side: int in sides:
		_play.open(side)
	while not _table.view(HOST).to_wake().is_empty():
		await _table.send(HOST, RequestKinds.WAKE_NEXT)
		for side: int in picks:
			if not _table.view(side).awake().is_empty():
				await _table.act(side, RequestKinds.PICK, {"targets": picks[side].map(_table.id)})
	await _table.send(HOST, RequestKinds.WAKE_NEXT)
	await _play.next_until(Phases.DAWN)


func _kill_at_night(target: int) -> void:
	await _table.next_phase(Phases.NIGHT)
	while _table.view(IMP).awake().is_empty():
		await _table.send(HOST, RequestKinds.WAKE_NEXT)
	await _table.act(IMP, RequestKinds.PICK, {"targets": [_table.id(target)]})
	await _table.next_phase(Phases.DAWN)


func _text(side: int) -> String:
	return _play.panel(side).prompt.text


func _marks(side: int) -> Array[StringName]:
	return _play.game(HOST).circle.token(_table.id(side)).marks


func _role_text(side: int, player: int) -> String:
	return _play.game(side).table.token(_table.id(player)).role_label.text


func _assert_fits() -> void:
	await wait_process_frames(2)
	for side: int in _play.windows:
		var game := _play.game(side)
		var needed := (game.get_node("Margin") as Control).get_combined_minimum_size()
		assert_lte(needed.y, 360.0, "side %d" % side)
		assert_lte(needed.x, 640.0, "side %d" % side)
	var middle := _play.teller().get_global_rect()
	for token in _play.game(HOST).circle.tokens():
		var is_free := not token.get_global_rect().intersects(middle)
		assert_true(is_free, "%s lies under %s" % [token.name_label.text, middle])
