extends GutTest
## IT-TOOL-UI: the Storyteller's tools, used with the buttons on their screen: undo, the timer,
## notes, announcements and ending the game. Side 0 is the host and the Storyteller.

const HOST := OnlineTable.HOST
const IMP := 1
const POISONER := 2
const EMPATH := 3
const SLAYER := 4
const CHEF := 5
const ROLE_IDS := [Roles.IMP, Roles.POISONER, Roles.EMPATH, Roles.SLAYER, Roles.CHEF]

var _table: OnlineTable
var _play: GameWindows


func before_each() -> void:
	_table = add_child_autofree(OnlineTable.new())
	_play = add_child_autofree(GameWindows.new())
	_play.table = _table


func after_each() -> void:
	await _table.close()


func test_it_tool_ui_01_st_13_undo_names_the_step() -> void:
	await _start([IMP])
	assert_eq(_undo_text(), "Undo")
	assert_true(_play.game(HOST).undo_button.disabled, "nothing happened yet")
	assert_false(_play.game(IMP).undo_button.visible)
	assert_false(_play.game(IMP).tools_button.visible)

	await _play.next()
	assert_eq(_undo_text(), "Undo: waking P2")
	await _table.send(POISONER, RequestKinds.PICK, {"targets": [_table.id(CHEF)]})
	assert_eq(_undo_text(), "Undo: P2's choice", "it still waits")
	await _play.agree()
	assert_eq(_undo_text(), "Undo: P2's choice")
	await _play.next()
	assert_eq(_undo_text(), "Undo: telling P5", "the Chef was woken and told at once")
	await _play.next()
	await _play.next()
	assert_eq(_undo_text(), "Undo: ending the night")

	for text: String in ["starting the talks", "starting the discussion", "opening nominations"]:
		await _play.next()
		assert_eq(_undo_text(), "Undo: " + text)
	await _table.act(IMP, RequestKinds.NOMINATE, {"target": _table.id(CHEF)})
	assert_eq(_undo_text(), "Undo: P1's nomination")
	for side: int in [IMP, POISONER, EMPATH]:
		await _table.send(side, RequestKinds.RAISE_HAND)
	assert_eq(_undo_text(), "Undo: P1's nomination", "a hand isn't a step")
	await _play.next()
	assert_eq(_undo_text(), "Undo: closing the vote")
	await _table.act(SLAYER, RequestKinds.CLAIM, {"target": _table.id(EMPATH)})
	assert_eq(_undo_text(), "Undo: P4's claim")
	await _play.next()
	assert_eq(_undo_text(), "Undo: the execution")
	await _play.next()
	assert_eq(_undo_text(), "Undo: going to dusk")
	await _play.next()
	assert_eq(_undo_text(), "Undo: starting the night")


func test_it_tool_ui_02_st_13_st_14_undo_asks_if_it_was_seen() -> void:
	await _start([])
	await _table.next_phase(Phases.TALKS)
	assert_true(await _play.press(_play.game(HOST).undo_button))
	assert_eq(_table.view(IMP).phase(), Phases.DAWN, "nobody saw anything, so at once")

	await _table.act(SLAYER, RequestKinds.CLAIM, {"target": _table.id(EMPATH)})
	await _play.press(_play.game(HOST).undo_button)
	var confirm := _play.game(HOST).confirm
	assert_eq(confirm.question.text, "People have already seen this. Take back P4's claim?")
	await _play.press(confirm.no_button)
	assert_eq(_undo_text(), "Undo: P4's claim")
	await _play.press(_play.game(HOST).undo_button)
	await _play.sure(HOST)
	assert_eq(_undo_text(), "Undo", "the day is as far back as it goes")

	# Another step while they are asked must not be taken back instead
	await _table.act(CHEF, RequestKinds.CLAIM, {"target": _table.id(EMPATH)})
	await _play.press(_play.game(HOST).undo_button)
	await _table.send(IMP, RequestKinds.CLAIM, {"target": _table.id(EMPATH)})
	await _play.sure(HOST)
	assert_eq(_table.view(IMP).waiting()["kind"], RequestKinds.CLAIM)
	assert_string_starts_with(_play.game(HOST).message.text, "Something else happened")


func test_it_tool_ui_03_st_05_timer() -> void:
	await _start([IMP])
	var bar := _play.game(HOST).phase_bar
	assert_false(bar.controls.visible, "nights have no timer")
	await _table.next_phase(Phases.TALKS)
	assert_true(bar.controls.visible)
	assert_false(_play.game(IMP).phase_bar.controls.visible)

	await _play.press(bar.pause_button)
	assert_eq(bar.pause_button.text, "Resume")
	assert_string_contains(_play.game(IMP).phase_bar.time_label.text, "(paused)")
	await _play.press(bar.less_button)
	assert_almost_eq(_table.view(IMP).time_left(), 270.0, 1.0)
	await _play.press(bar.more_button)
	await _play.press(bar.more_button)
	assert_almost_eq(_table.view(IMP).time_left(), 330.0, 1.0)
	await _play.press(bar.pause_button)
	assert_false(_table.view(IMP).is_timer_paused())
	await _play.press(bar.reset_button)
	assert_almost_eq(_table.view(IMP).time_left(), 300.0, 1.0)

	GameManager.timer.start(0.01)
	GameManager.timer.changed.emit()
	await _table.send(HOST, RequestKinds.ANNOUNCE, {"announcement": Announcements.QUIET})
	await wait_seconds(0.1)
	assert_eq(bar.time_label.text, "Time's up")
	assert_true(bar.less_button.disabled)
	assert_true(bar.pause_button.disabled)
	await _play.press(bar.more_button)
	assert_almost_eq(_table.view(IMP).time_left(), 30.0, 1.0)


func test_it_tool_ui_04_st_02_phase_lengths_during_the_game() -> void:
	await _start([])
	await _table.next_phase(Phases.TALKS)
	var game := _play.game(HOST)
	await _play.press(game.tools_button)
	await _play.press(game.tools.lengths_button)
	assert_false(game.tools.visible)
	assert_true(game.phase_lengths.visible)
	await _play.press(game.phase_lengths.row(Phases.DISCUSSION).less_button)
	assert_eq(_table.sides[IMP].room.phase_seconds[Phases.DISCUSSION], 150.0)
	await _play.press(game.phase_lengths.back_button)
	await _play.next()
	assert_almost_eq(_table.view(IMP).time_left(), 150.0, 1.0)


func test_it_tool_ui_05_st_01_notes() -> void:
	await _start([IMP])
	await _table.next_phase(Phases.TALKS)
	var note := _play.teller().note
	await _play.click(HOST, CHEF)
	assert_eq(note.placeholder_text, "Write a note about P5")
	note.grab_focus()
	note.text = "says they're the Monk"

	# Something else happens while they type
	await _table.send(HOST, RequestKinds.PAUSE_TIMER, {"is_paused": true})
	assert_eq(note.text, "says they're the Monk")
	# Clicking someone else saves it, for the right player
	await _play.click(HOST, IMP)
	await _settle()
	assert_eq(note.text, "")
	assert_eq(_token(CHEF).note_label.text, "note")
	assert_string_contains(_token(CHEF).tooltip_text, "Note: says they're the Monk")
	assert_false(_token(IMP).note_label.visible)
	var seen := _play.game(IMP).list.token(_table.id(CHEF))
	assert_false(seen.tooltip_text.to_lower().contains("note"))

	# Enter saves it too, and an empty one is gone
	await _play.click(HOST, CHEF)
	assert_eq(note.text, "says they're the Monk")
	note.grab_focus()
	note.text = ""
	note.text_submitted.emit("")
	await _settle()
	assert_false(_token(CHEF).note_label.visible)

	# Letting go of the player saves it as well
	note.grab_focus()
	note.text = "quiet"
	await _play.click(HOST, CHEF)
	await _settle()
	assert_false(_play.teller().person.visible)
	assert_string_contains(_token(CHEF).tooltip_text, "Note: quiet")


func test_it_tool_ui_05_st_01_notes_at_night_and_beside_statuses() -> void:
	await _start([])
	await _table.send(HOST, RequestKinds.WAKE_NEXT)
	await _table.act(POISONER, RequestKinds.PICK, {"targets": [_table.id(CHEF)]})
	await _play.click(HOST, CHEF)
	assert_true(_play.teller().note.is_visible_in_tree())
	assert_eq(_play.seen_buttons(HOST), [], "nothing else to do for them at night")
	await _table.send(HOST, RequestKinds.SET_NOTE, {"player": _table.id(CHEF), "text": "hello"})
	assert_eq(_play.teller().note.text, "hello")
	assert_eq(_token(CHEF).note_label.text, "poisoned", "one short note at most")


func test_it_tool_ui_06_st_07_announcements() -> void:
	await _start([IMP])
	await _table.join("Watcher")
	_play.open(6)
	await _table.next_phase(Phases.TALKS)
	var tools := _play.game(HOST).tools
	assert_eq(tools.announcements.get_child_count(), Announcements.ALL.size())
	await _play.press(_play.game(HOST).tools_button)
	await _play.press(tools.announcements.get_child(1))
	assert_false(tools.visible)
	for side: int in [HOST, IMP, 6]:
		var label := _play.game(side).phase_bar.announcement_label
		assert_eq(label.text, "Storyteller: Nominations open soon")
	assert_eq(_undo_text(), "Undo: starting the talks")

	# A later one takes its place, and the next phase ends it
	await _play.press(_play.game(HOST).tools_button)
	await _play.press(tools.announcements.get_child(3))
	var heard := _play.game(IMP).phase_bar.announcement_label
	assert_eq(heard.text, "Storyteller: Quiet, please")
	await _play.next()
	assert_eq(heard.text, "")


func test_it_tool_ui_07_st_09_ending_the_game() -> void:
	await _start([IMP])
	await _play.next()
	await _table.send(POISONER, RequestKinds.PICK, {"targets": [_table.id(CHEF)]})
	var tools := _play.game(HOST).tools
	await _play.press(_play.game(HOST).tools_button)
	assert_false(await _play.press(tools.good_button), "a question comes first")
	assert_false(await _play.press(tools.evil_button))
	assert_true(tools.ending_hint.visible)
	await _play.press(tools.back_button)
	await _play.agree()

	await _play.press(_play.game(HOST).tools_button)
	assert_false(tools.ending_hint.visible)
	await _play.press(tools.evil_button)
	assert_eq(_play.game(HOST).confirm.question.text, "End the game now? Evil wins.")
	assert_eq(_table.view(IMP).winner(), Winners.NONE, "it asks first")
	await _play.sure(HOST)
	assert_eq(_play.game(IMP).result_label.text, "Evil wins!")
	assert_false(tools.ending.visible)

	# By mistake
	assert_eq(_undo_text(), "Undo: ending the game")
	await _play.press(_play.game(HOST).undo_button)
	await _play.sure(HOST)
	assert_false(_play.game(IMP).result_label.visible)
	assert_true(tools.ending.visible)


func test_it_tool_ui_08_everything_fits_on_the_screen() -> void:
	var role_ids := ROLE_IDS.duplicate()
	role_ids.append_array(
		[Roles.SPY, Roles.SCARLET_WOMAN, Roles.RECLUSE, Roles.BUTLER, Roles.MONK, Roles.MAYOR]
	)
	role_ids.append_array([Roles.SOLDIER, Roles.UNDERTAKER, Roles.RAVENKEEPER, Roles.VIRGIN])
	await _table.open(0)
	for i in role_ids.size():
		await _table.join("Wwwwwwwwwwwwwwwwww%02d" % i)
	await _table.start_game(role_ids)
	var game := _play.open(HOST)
	_play.windows[HOST].set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_play.windows[HOST].size = Vector2(640, 360)
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.send(HOST, RequestKinds.PAUSE_TIMER, {"is_paused": true})
	await _table.send(HOST, RequestKinds.ANNOUNCE, {"announcement": Announcements.LAST_CHANCE})
	await _table.act(IMP, RequestKinds.NOMINATE, {"target": _table.id(CHEF)})
	await _table.drop(CHEF)
	await _table.send(HOST, RequestKinds.PAUSE_TIMER, {"is_paused": true})
	await _table.send(HOST, RequestKinds.ANNOUNCE, {"announcement": Announcements.LAST_CHANCE})
	await _play.click(HOST, CHEF)
	assert_true(_play.teller().gone_button.visible)
	assert_true(_play.teller().note.visible)
	game.tools.open()
	await wait_process_frames(3)
	for part: Control in [game.get_node("Margin"), game.tools.panel]:
		var needed := part.get_combined_minimum_size()
		assert_lte(needed.x, 640.0, part.name)
		assert_lte(needed.y, 360.0, part.name)
	var heard := game.phase_bar.announcement_label
	assert_gte(heard.size.x, heard.get_theme_font("font").get_string_size(heard.text).x)
	_assert_players_are_free()

	# The longest text: a tie with a long name
	game.tools.hide()
	for nominee: int in [CHEF, IMP]:
		if nominee == IMP:
			await _table.act(POISONER, RequestKinds.NOMINATE, {"target": _table.id(IMP)})
		for side in range(6, 15):
			await _table.send(side, RequestKinds.RAISE_HAND)
		await _table.send(HOST, RequestKinds.NEXT_PHASE)
	await _play.click(HOST, CHEF)
	assert_string_contains(_play.teller().prompt.text, "a tie with")
	await wait_process_frames(3)
	assert_lte(game.get_node("Margin").get_combined_minimum_size().y, 360.0)
	_assert_players_are_free()


## The buttons in the middle don't lie over the players.
func _assert_players_are_free() -> void:
	var game := _play.game(HOST)
	var middle := _play.teller().get_global_rect()
	for token in game.table.tokens():
		assert_false(middle.intersects(token.get_global_rect()), token.name_label.text)


func test_it_tool_ui_09_st_13_undo_only_takes_back_what_it_names() -> void:
	# The Storyteller isn't the host, so what they see can be a moment old
	var teller_side := 6
	await _table.open(teller_side)
	await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(teller_side)})
	# The host got their seat, the last one
	var seats := [IMP, POISONER, EMPATH, SLAYER, CHEF, HOST]
	var role_ids := ROLE_IDS + [Roles.BUTLER]
	for i in seats.size():
		var data := {"member": _table.id(seats[i]), "role": role_ids[i]}
		await _table.send(teller_side, RequestKinds.ASSIGN_ROLE, data)
	await _table.send(teller_side, RequestKinds.START_GAME)
	await _table.confirm_all()
	var game := _play.open(teller_side)
	await _table.send(teller_side, RequestKinds.WAKE_NEXT)
	assert_eq(game.undo_button.text, "Undo: waking P2")

	# Their choice reaches the host just before the click
	var member := _table.host_room().member_by_id(_table.id(POISONER))
	var data := {"targets": [_table.id(CHEF)]}
	_table.sides[HOST]._handle(member, RequestKinds.PICK, data)
	await _play.press(game.undo_button)
	assert_false(_table.view(POISONER).waiting().is_empty(), "nobody asked to undo that")
	assert_eq(game.undo_button.text, "Undo: P2's choice")
	await _play.press(game.undo_button)
	assert_true(_table.view(POISONER).waiting().is_empty())
	assert_eq(game.undo_button.text, "Undo: waking P2")

	# Two clicks before the first one is answered
	await _table.next_phase(Phases.NOMINATIONS)
	for i in 2:
		game.undo_button.pressed.emit()
	await _table.settle()
	assert_eq(GameManager.phase, Phases.DISCUSSION)


func test_it_tool_ui_10_st_13_a_double_click_when_the_storyteller_hosts() -> void:
	await _start([])
	await _table.next_phase(Phases.NOMINATIONS)
	var viewport: SubViewport = add_child_autofree(SubViewport.new())
	await GameWindows.double_click(viewport, _play.windows[HOST], _play.game(HOST).undo_button)
	assert_eq(GameManager.phase, Phases.DISCUSSION)


func test_it_tool_ui_11_st_05_a_double_click_pauses_once() -> void:
	await _start([])
	await _table.next_phase(Phases.TALKS)
	var button := _play.game(HOST).phase_bar.pause_button
	var viewport: SubViewport = add_child_autofree(SubViewport.new())
	await GameWindows.double_click(viewport, _play.windows[HOST], button)
	assert_true(GameManager.timer.paused)


func test_it_tool_ui_12_rule_40_undoing_the_start_names_every_choice() -> void:
	const FORTUNE_TELLER := 6
	var role_ids := ROLE_IDS + [Roles.FORTUNE_TELLER, Roles.MONK]
	await _table.open(role_ids.size())
	await _table.start_game(role_ids)
	_play.open(HOST)
	assert_eq(_undo_text(), "Undo: the last answer")

	# Even someone the choices weren't about
	var slayer := _table.id(SLAYER)
	_table.sides[SLAYER].leave_room()
	await _table.until(func() -> bool: return GameManager.player_by_id(slayer).departed)
	await _table.settle()
	assert_eq(_undo_text(), "Undo: all the choices before the first night")
	await _play.press(_play.game(HOST).undo_button)
	assert_eq(
		_play.game(HOST).confirm.question.text,
		"People have already seen this. Take back all the choices before the first night?"
	)
	await _play.sure(HOST)
	assert_eq(_table.view(HOST).question()["about"], _table.id(FORTUNE_TELLER), "the first one")

	await _table.confirm()
	assert_eq(_undo_text(), "Undo: the last answer", "only that one this time")
	await _table.confirm_all()
	assert_eq(_undo_text(), "Undo: the last answer")


## Five players in the first night. Opens a window for the Storyteller and for each of
## [param sides].
func _start(sides: Array) -> void:
	await _table.open(ROLE_IDS.size())
	await _table.start_game(ROLE_IDS)
	_play.open(HOST)
	for side: int in sides:
		_play.open(side)


func _undo_text() -> String:
	return _play.game(HOST).undo_button.text


func _token(side: int) -> PlayerToken:
	return _play.game(HOST).circle.token(_table.id(side))


## A note is sent at the end of the frame.
func _settle() -> void:
	await wait_process_frames(2)
	await _table.settle()
