# gdlint:disable=max-public-methods
extends GutTest
## IT-NIGHT-UI: the night, played with the buttons on each person's screen. Side 0 is the host and
## the Storyteller.

const HOST := OnlineTable.HOST
const IMP := 1
const POISONER := 2
const MONK := 3
const EMPATH := 4
const FORTUNE_TELLER := 6
const CHEF := 7
const BUTLER := 9
const ROLE_IDS := [
	Roles.IMP,
	Roles.POISONER,
	Roles.MONK,
	Roles.EMPATH,
	Roles.SAINT,
	Roles.FORTUNE_TELLER,
	Roles.CHEF,
	Roles.SLAYER,
	Roles.BUTLER,
]
## Everyone who can wake, and enough others.
const ALL_WAKING := [
	Roles.IMP,
	Roles.POISONER,
	Roles.SPY,
	Roles.SCARLET_WOMAN,
	Roles.BUTLER,
	Roles.RECLUSE,
	Roles.WASHERWOMAN,
	Roles.LIBRARIAN,
	Roles.INVESTIGATOR,
	Roles.CHEF,
	Roles.EMPATH,
	Roles.FORTUNE_TELLER,
	Roles.UNDERTAKER,
	Roles.MONK,
	Roles.RAVENKEEPER,
]
const MAIN := preload("res://scenes/main.tscn")

var _table: OnlineTable
var _windows: Dictionary[int, Main] = {}
var _path := "user://test_night_%d.cfg" % OS.get_process_id()


func before_each() -> void:
	_table = add_child_autofree(OnlineTable.new())
	_windows = {}


func after_each() -> void:
	await _table.close()
	DirAccess.remove_absolute(_path)


func test_it_night_ui_01_st_06_every_role_that_wakes() -> void:
	await _start(ALL_WAKING, range(1, ALL_WAKING.size() + 1))
	assert_eq(
		await _play_night({2: [8], 5: [1], 12: [1, 7]}),
		[2, 3, 7, 8, 9, 10, 11, 12, 5],
		"in the night order"
	)
	for side: int in [1, 2, 3, 4]:
		assert_string_contains(_learned(side), "Minion", "evil knows each other")
	for side: int in [7, 8, 9]:
		assert_string_contains(_learned(side), " or ", "one of two players")
	assert_string_contains(_learned(10), "next to each other")
	assert_string_contains(_learned(11), "of them")
	assert_eq(_learned(12), "Is the Demon one of P1 and P7? Yes.")
	assert_string_contains(_learned(3), "P1: Imp")
	for side: int in [5, 6, 13, 14, 15]:
		assert_eq(_learned(side), "", "nothing to learn for %d" % side)

	# They die by execution, and the Ravenkeeper at night
	await _table.vote(1, 6, range(1, 12))
	await _table.next_phase(Phases.DUSK)
	_teller().next_button.pressed.emit()
	await _table.settle()
	assert_eq(_table.view(HOST).phase(), Phases.NIGHT)
	for side in range(1, 16):
		assert_eq(_learned(side), "", "last night's news is gone")
	assert_eq(
		await _play_night({2: [7], 14: [11], 1: [15], 15: [2], 12: [7, 8], 5: [2]}),
		[2, 14, 3, 1, 15, 13, 11, 12, 5]
	)
	assert_eq(_learned(15), "P2 is the Poisoner.")
	assert_string_starts_with(_learned(13), "P6 is the ")
	assert_eq(_learned(12), "Is the Demon one of P7 and P8? No.")
	assert_false(_table.player(15).alive)
	assert_true(_table.player(7).has_status(Statuses.POISONED))
	assert_true(_table.player(2).has_status(Statuses.MASTER))


func test_it_night_ui_02_rule_12_a_sleeping_screen_never_changes() -> void:
	await _start(ROLE_IDS, [POISONER, FORTUNE_TELLER, EMPATH, MONK, CHEF, IMP, 5, 8, 9])
	await _table.next_phase(Phases.NIGHT)
	var late: int = await _table.join("Late")
	_open_window(late)
	var asleep := {}
	for side: int in _windows:
		if side != HOST:
			asleep[side] = _screen(side)
	assert_eq(_panel(CHEF).prompt.text, "It's night. Everyone is asleep.")

	var teller := _teller()
	while not _table.view(HOST).to_wake().is_empty():
		teller.next_button.pressed.emit()
		await _table.settle()
		var awake := _awake_side()
		_assert_asleep(asleep, awake)
		assert_ne(_panel(awake).prompt.text, asleep[awake][0])
		if _panel(awake).choose_button.visible:
			await _pick(awake, _some_targets(awake))
			_assert_asleep(asleep, awake)
		await _agree()
		_assert_asleep(asleep, awake)
		# Afterwards they look like everyone else, apart from what they learned
		_panel(awake).read_button.pressed.emit()
		assert_eq(_screen(awake), asleep[awake], "side %d" % awake)


func test_it_night_ui_03_st_12_sent_back() -> void:
	await _start(ROLE_IDS, [POISONER])
	var panel := _panel(POISONER)
	_teller().next_button.pressed.emit()
	await _table.settle()
	assert_eq(panel.prompt.text, "You are awake. Choose a player to poison.")
	assert_true(panel.choose_button.disabled)
	await _pick(POISONER, [EMPATH])
	assert_eq(panel.prompt.text, "You chose P4. Wait for the Storyteller.")
	assert_false(panel.choose_button.visible)
	assert_eq(_teller().question.action_label.text, "P2 chose P4.")
	assert_eq(_teller().question.back_button.text, "Send back")

	_teller().question.back_button.pressed.emit()
	await _table.settle()
	assert_eq(panel.prompt.text, "The Storyteller asks you to choose again.")
	assert_true(panel.choose_button.disabled, "nothing is chosen anymore")
	await _pick(POISONER, [MONK])
	await _agree()
	assert_true(_table.player(MONK).has_status(Statuses.POISONED))
	assert_false(_table.player(EMPATH).has_status(Statuses.POISONED))


func test_it_night_ui_04_net_11_dropping_while_awake() -> void:
	await _start(ROLE_IDS, [POISONER])
	_teller().next_button.pressed.emit()
	await _table.settle()
	await _table.drop(POISONER)
	await _table.bring_back(POISONER)
	assert_true(_panel(POISONER).choose_button.visible)
	await _pick(POISONER, [MONK])
	await _agree()
	assert_true(_table.player(MONK).has_status(Statuses.POISONED))


func test_it_night_ui_05_st_16_the_storyteller_clicks_for_them() -> void:
	await _start(ROLE_IDS, [POISONER])
	var teller := _teller()
	teller.next_button.pressed.emit()
	await _table.settle()
	assert_eq(teller.next_button.text, "Choose for P2")
	assert_true(teller.next_button.disabled)
	_game(HOST).circle.token(_table.id(EMPATH)).pressed.emit()
	assert_false(teller.next_button.disabled)
	teller.next_button.pressed.emit()
	assert_false(_table.player(EMPATH).has_status(Statuses.POISONED), "it asks first")
	_game(HOST).confirm.yes_button.pressed.emit()
	await _table.settle()
	assert_true(_table.player(EMPATH).has_status(Statuses.POISONED))
	assert_eq(_panel(POISONER).prompt.text, "It's night. Everyone is asleep.")


func test_it_night_ui_06_st_06_skipping_someone() -> void:
	await _start(ROLE_IDS, [])
	var teller := _teller()
	teller.next_button.pressed.emit()
	await _table.settle()
	teller.skip_button.pressed.emit()
	assert_eq(_awake_side(), POISONER, "it asks first")
	_game(HOST).confirm.yes_button.pressed.emit()
	await _table.settle()
	assert_eq(_awake_side(), CHEF)
	assert_true(teller.question.visible, "their question opens at once")


func test_it_night_ui_07_st_13_undo_does_not_ask_again_by_itself() -> void:
	await _start([Roles.IMP, Roles.BARON, Roles.CHEF, Roles.SAINT, Roles.DRUNK], [])
	var teller := _teller()
	await _agree()
	while _awake_side() != 3:
		teller.next_button.pressed.emit()
		await _table.settle()
		if _awake_side() != 3:
			await _agree()
	assert_true(teller.question.visible)
	await _table.send(HOST, RequestKinds.UNDO)
	assert_false(teller.question.visible)
	assert_eq(teller.next_button.text, "Tell P3")
	await _table.send(HOST, RequestKinds.UNDO)
	assert_eq(_awake_side(), -1, "so it can go further back")

	# Or they put it off
	teller.next_button.pressed.emit()
	await _table.settle()
	teller.question.back_button.pressed.emit()
	await _table.settle()
	assert_false(teller.question.visible)
	teller.next_button.pressed.emit()
	await _table.settle()
	assert_true(teller.question.visible)


func test_it_night_ui_08_st_06_the_button_names_the_next_step() -> void:
	await _start(ROLE_IDS, [])
	var teller := _teller()
	assert_eq(teller.next_button.text, "Wake P2 (Poisoner)")
	assert_eq(teller.order.text, "After that: Chef, Empath, Fortune Teller and 1 more")
	assert_eq(teller.order.tooltip_text, "P7 (Chef)\nP4 (Empath)\nP6 (Fortune Teller)\nP9 (Butler)")
	await _play_night({POISONER: [5], FORTUNE_TELLER: [5, 8], 9: [1]}, false)
	assert_eq(teller.order.text, "Click a player for more.")
	assert_eq(teller.next_button.text, "End the night")
	var seen := []
	for i in 6:
		teller.next_button.pressed.emit()
		await _table.settle()
		seen.append([_table.view(HOST).phase(), teller.next_button.text])
	assert_eq(
		seen,
		[
			[Phases.DAWN, "Start the talks"],
			[Phases.TALKS, "Start the discussion"],
			[Phases.DISCUSSION, "Open nominations"],
			[Phases.NOMINATIONS, "End the day"],
			[Phases.DUSK, "Start the night"],
			[Phases.NIGHT, "Wake P2 (Poisoner)"],
		]
	)


func test_it_night_ui_09_what_they_learned_stays_until_read() -> void:
	await _start(ROLE_IDS, [CHEF, IMP])
	await _play_night({POISONER: [5], FORTUNE_TELLER: [5, 8], 9: [1]}, false)
	var before := _learned(CHEF)
	assert_ne(before, "")
	await _table.next_phase(Phases.TALKS)
	await _table.drop(5)
	assert_eq(_learned(CHEF), before)
	_panel(CHEF).read_button.pressed.emit()
	assert_eq(_learned(CHEF), "")
	await _table.next_phase(Phases.DISCUSSION)
	assert_eq(_learned(CHEF), "", "and doesn't come back")


func test_it_night_ui_10_waking_up_puts_the_role_card_away() -> void:
	await _table.open(ROLE_IDS.size())
	_open_window(HOST)
	var game := _open_window(POISONER).game
	await _table.start_game(ROLE_IDS)
	assert_true(game.card.visible)
	assert_false(game.middle.visible, "nothing shines through")
	_teller().next_button.pressed.emit()
	await _table.settle()
	assert_false(game.card.visible)
	assert_true(game.player_panel.choose_button.is_visible_in_tree())


func test_it_night_ui_11_everything_fits_on_the_screen() -> void:
	await _start(ALL_WAKING, [3, 12])
	for side: int in _windows:
		_windows[side].set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		_windows[side].size = Vector2(640, 360)
	var teller := _teller()
	while not _table.view(HOST).to_wake().is_empty():
		teller.next_button.pressed.emit()
		await _table.settle()
		await _assert_fits()
		var awake := _awake_side()
		if _windows.has(awake) and _panel(awake).choose_button.visible:
			await _pick(awake, _some_targets(awake))
			await _assert_fits()
		elif teller.skip_button.visible:
			for side in _some_targets(awake):
				_game(HOST).circle.token(_table.id(side)).pressed.emit()
			teller.next_button.pressed.emit()
			_game(HOST).confirm.yes_button.pressed.emit()
			await _table.settle()
		await _agree()
		await _assert_fits()


func test_it_night_ui_12_st_16_skipping_to_someone_who_also_chooses() -> void:
	await _start(ROLE_IDS, [])
	await _wake_up_to(FORTUNE_TELLER)
	var teller := _teller()
	_game(HOST).circle.token(_table.id(BUTLER)).pressed.emit()
	teller.skip_button.pressed.emit()
	_game(HOST).confirm.yes_button.pressed.emit()
	await _table.settle()
	assert_eq(_awake_side(), BUTLER)
	assert_eq(_game(HOST).circle.selection, [], "that was for the Fortune Teller")
	assert_true(teller.next_button.disabled)
	assert_true(_game(HOST).circle.token(_table.id(BUTLER)).disabled, "not their own Master")
	_game(HOST).circle.token(_table.id(IMP)).pressed.emit()
	assert_false(teller.next_button.disabled, "one is enough for the Butler")


func test_it_night_ui_13_st_13_undo_after_not_skipping_after_all() -> void:
	await _start(ROLE_IDS, [])
	await _wake_up_to(FORTUNE_TELLER)
	_teller().skip_button.pressed.emit()
	_game(HOST).confirm.no_button.pressed.emit()
	assert_eq(_awake_side(), FORTUNE_TELLER)
	await _table.send(HOST, RequestKinds.UNDO)
	await _table.send(HOST, RequestKinds.UNDO)
	assert_eq(_awake_side(), EMPATH)
	assert_false(_teller().question.visible, "undo doesn't ask again by itself")


func test_it_night_ui_14_net_04_a_double_click_is_one_step() -> void:
	# The Storyteller isn't the host, so the second click is sent before the first one is answered
	var teller_side := 1
	await _table.open(5)
	await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(teller_side)})
	var sides := [HOST, 2, 3, 4, 5]
	var role_ids := [Roles.IMP, Roles.POISONER, Roles.CHEF, Roles.EMPATH, Roles.MONK]
	for i in sides.size():
		var data := {"member": _table.id(sides[i]), "role": role_ids[i]}
		await _table.send(teller_side, RequestKinds.ASSIGN_ROLE, data)
	await _table.send(teller_side, RequestKinds.START_GAME)
	await _table.confirm_all()
	var button := _open_window(teller_side).game.storyteller_panel.next_button
	for i in 2:
		button.pressed.emit()
	await _table.settle()
	var awake: Dictionary = _table.view(teller_side).awake()
	assert_eq(awake.get("player", &""), _table.id(2), "the Poisoner isn't skipped")

	await _table.next_phase(Phases.DAWN)
	for i in 2:
		button.pressed.emit()
	await _table.settle()
	assert_eq(GameManager.phase, Phases.TALKS)


func test_it_night_ui_15_st_13_undo_after_skipping_the_last_one() -> void:
	var butler := 6
	var role_ids := [Roles.IMP, Roles.POISONER, Roles.MONK, Roles.EMPATH, Roles.CHEF, Roles.BUTLER]
	await _start(role_ids, [])
	await _wake_up_to(butler)
	_teller().skip_button.pressed.emit()
	_game(HOST).confirm.yes_button.pressed.emit()
	await _table.settle()
	assert_eq(_awake_side(), -1, "nobody else wakes")
	for i in 3:
		await _table.send(HOST, RequestKinds.UNDO)
	assert_eq(_awake_side(), EMPATH)
	assert_false(_teller().question.visible, "undo doesn't tell them again by itself")


func test_it_night_ui_16_a_double_click_when_the_storyteller_hosts() -> void:
	await _start(ROLE_IDS, [])
	await _table.next_phase(Phases.DAWN)
	var viewport: SubViewport = add_child_autofree(SubViewport.new())
	for phase: StringName in [Phases.TALKS, Phases.DISCUSSION]:
		await GameWindows.double_click(viewport, _windows[HOST], _teller().next_button)
		assert_eq(GameManager.phase, phase, "one step, though the host sees it at once")


func test_it_night_ui_17_the_question_closes_when_the_turn_ends() -> void:
	await _start(ROLE_IDS, [POISONER, FORTUNE_TELLER])
	await _table.send(HOST, RequestKinds.WAKE_NEXT)
	var game := _game(POISONER)
	game.list.token(_table.id(IMP)).pressed.emit()
	game.player_panel.choose_button.pressed.emit()
	assert_true(game.confirm.visible)
	await _table.send(HOST, RequestKinds.WAKE_NEXT)
	assert_false(game.confirm.visible, "they were skipped")

	# Not a question about something else
	while _awake_side() != FORTUNE_TELLER:
		await _table.send(HOST, RequestKinds.WAKE_NEXT)
	game = _game(FORTUNE_TELLER)
	for side: int in [IMP, BUTLER]:
		game.list.token(_table.id(side)).pressed.emit()
	game.player_panel.choose_button.pressed.emit()
	game.confirm.no_button.pressed.emit()
	game.menu.leave_button.pressed.emit()
	await _table.send(HOST, RequestKinds.WAKE_NEXT)
	assert_true(game.confirm.visible, "they may still want to leave")


func test_it_night_ui_18_rule_40_someone_leaves_while_another_chooses() -> void:
	await _start(ROLE_IDS, [FORTUNE_TELLER])
	await _wake_up_to(FORTUNE_TELLER)
	var gone := _table.id(BUTLER)
	var stays := _table.id(IMP)
	var dropped := _table.id(CHEF)
	var tables: Array[PlayerTable] = [_game(FORTUNE_TELLER).list, _game(HOST).circle]
	for table in tables:
		table.token(stays).pressed.emit()
		table.token(gone).pressed.emit()

	# Whoever only lost their connection can still be chosen
	await _table.drop(CHEF)
	for table in tables:
		assert_eq(table.selection, [stays, gone])
		assert_false(table.token(dropped).disabled)

	_table.sides[BUTLER].leave_room()
	await _table.until(func() -> bool: return _table.host_room().member_by_id(gone) == null)
	await _table.settle()
	for table in tables:
		assert_true(table.token(gone).disabled)
		assert_eq(table.selection, [stays], "the rest of the choice stays")
	assert_true(_game(FORTUNE_TELLER).player_panel.choose_button.disabled)
	assert_true(_teller().next_button.disabled)


func test_it_night_ui_19_rule_40_the_chosen_one_leaves_during_the_question() -> void:
	await _start(ROLE_IDS, [POISONER])
	await _table.send(HOST, RequestKinds.WAKE_NEXT)
	var game := _game(POISONER)
	var gone := _table.id(BUTLER)
	game.list.token(gone).pressed.emit()
	game.player_panel.choose_button.pressed.emit()
	assert_true(game.confirm.visible)
	await _table.drop(CHEF)
	assert_true(game.confirm.visible, "that changes nothing for them")
	_table.sides[BUTLER].leave_room()
	await _table.until(func() -> bool: return _table.host_room().member_by_id(gone) == null)
	await _table.settle()
	assert_false(game.confirm.visible, "it would be refused")


## Until [param side] is awake. Whoever comes before them learns or picks something.
func _wake_up_to(side: int) -> void:
	await _table.send(HOST, RequestKinds.WAKE_NEXT)
	while _awake_side() != side:
		if _table.view(HOST).awake()["pick_count"] == 0:
			await _table.act(HOST, RequestKinds.GIVE_INFO)
		else:
			var data := {"targets": _some_targets(_awake_side()).map(_table.id)}
			await _table.act(_awake_side(), RequestKinds.PICK, data)
		await _table.send(HOST, RequestKinds.WAKE_NEXT)


## Starts a game, with a window for the Storyteller and for each of [param sides]. Everyone put
## their role card away.
func _start(role_ids: Array, sides: Array) -> void:
	await _table.open(role_ids.size())
	await _table.start_game(role_ids)
	_open_window(HOST)
	for side: int in sides:
		_open_window(side).game.card.hide()


## Plays a night with the buttons until everyone had their turn. [param picks] is who each side
## clicks. Without [param has_windows], the Storyteller clicks for them. Returns who woke.
func _play_night(picks: Dictionary, has_windows := true) -> Array:
	var woke := []
	while not _table.view(HOST).to_wake().is_empty():
		_teller().next_button.pressed.emit()
		await _table.settle()
		var awake := _awake_side()
		woke.append(awake)
		if _table.view(HOST).awake().get("pick_count", 0) > 0 and has_windows:
			await _pick(awake, picks[awake])
		elif _teller().skip_button.visible:
			for side: int in picks[awake]:
				_game(HOST).circle.token(_table.id(side)).pressed.emit()
			_teller().next_button.pressed.emit()
			_game(HOST).confirm.yes_button.pressed.emit()
			await _table.settle()
		await _agree()
	return woke


## [param side] clicks [param targets] in the list, then says that they are sure.
func _pick(side: int, targets: Array) -> void:
	var game := _game(side)
	for target: int in targets:
		game.list.token(_table.id(target)).pressed.emit()
	assert_false(game.player_panel.choose_button.disabled)
	game.player_panel.choose_button.pressed.emit()
	assert_true(_table.view(side).waiting().is_empty(), "it asks first")
	game.confirm.yes_button.pressed.emit()
	await _table.settle()


## The Storyteller presses the button of each open question.
func _agree() -> void:
	while _teller().question.visible:
		assert_false(_teller().question.confirm_button.disabled)
		_teller().question.confirm_button.pressed.emit()
		await _table.settle()


## As many players as [param side] may choose.
func _some_targets(side: int) -> Array:
	var awake := _table.view(HOST).awake()
	var ids: Array = awake["targets"].slice(0, awake["pick_count"])
	assert_eq(awake["player"], _table.id(side))
	return ids.map(func(id: StringName) -> int: return _side_of(id))


## Who is awake, or -1.
func _awake_side() -> int:
	return _side_of(_table.view(HOST).awake().get("player", &""))


func _side_of(id: StringName) -> int:
	for side in _table.sides.size():
		if id != &"" and _table.id(side) == id:
			return side
	return -1


func _learned(side: int) -> String:
	var panel := _panel(side)
	return panel.learned_label.text if panel.learned.visible else ""


func _assert_asleep(before: Dictionary, awake: int) -> void:
	for side: int in before:
		if side != awake:
			# Whoever had their turn may still read what they learned
			_panel(side).read_button.pressed.emit()
			assert_eq(_screen(side), before[side], "side %d" % side)


## Everything that can be read or pressed on the screen of [param side], the prompt first.
func _screen(side: int) -> Array:
	var out := [_panel(side).prompt.text]
	for control: Control in _windows[side].find_children("*", "Control", true, false):
		if control.is_visible_in_tree() and (control is Label or control is Button):
			var button := control as Button
			var is_disabled := button != null and button.disabled
			out.append([control.get("text"), is_disabled, control.modulate, control.tooltip_text])
	return out


func _assert_fits() -> void:
	await wait_process_frames(2)
	for side: int in _windows:
		var needed := (_game(side).get_node("Margin") as Control).get_combined_minimum_size()
		assert_lte(needed.y, 360.0, "side %d" % side)
		assert_lte(needed.x, 640.0, "side %d" % side)
		if side == HOST:
			var middle := _teller().get_global_rect()
			for token in _game(HOST).circle.tokens():
				var is_free := not token.get_global_rect().intersects(middle)
				assert_true(is_free, "%s lies under %s" % [token.name_label.text, middle])


func _teller() -> StorytellerPanel:
	return _game(HOST).storyteller_panel


func _panel(side: int) -> PlayerPanel:
	return _game(side).player_panel


func _game(side: int) -> GameScreen:
	return _windows[side].game


func _open_window(side: int) -> Main:
	var window: Main = MAIN.instantiate()
	window.network = _table.sides[side]
	window.settings = Settings.new(_path)
	_windows[side] = window
	return add_child_autofree(window)
