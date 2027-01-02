extends GutTest
## IT-LIST: hiding the player list, and the keys and hints of the buttons at the bottom (PLAY-24).
## Presses real keys, so each screen gets a window of its own. Side 0 is the host and the
## Storyteller.

const HOST := OnlineTable.HOST
const IMP := 1
const POISONER := 2
const EMPATH := 3
const SLAYER := 4
const CHEF := 5
const SPECTATOR := 6
const ROLE_IDS := [Roles.IMP, Roles.POISONER, Roles.EMPATH, Roles.SLAYER, Roles.CHEF]
const SCREEN := Vector2i(640, 360)

var _table: OnlineTable
var _play: GameWindows


func before_each() -> void:
	_table = add_child_autofree(OnlineTable.new())
	_play = add_child_autofree(GameWindows.new())
	_play.table = _table
	await _table.open(ROLE_IDS.size())
	await _table.start_game(ROLE_IDS)
	await _table.join("Watcher")


func after_each() -> void:
	InputMap.load_from_project_settings()
	await _table.close()


func test_it_list_01_play_24_hiding_and_showing() -> void:
	for side: int in [CHEF, SPECTATOR]:
		var game := await _open(side)
		assert_true(game.list.is_visible_in_tree(), "new players see it")
		assert_true(await _play.press(game.players_button))
		assert_false(game.list.is_visible_in_tree())
		_key(side, KEY_Q)
		assert_true(game.list.is_visible_in_tree())
		# Holding it down doesn't make it flicker
		_key(side, KEY_Q, {"echo": true})
		assert_true(game.list.is_visible_in_tree())
		_key(side, KEY_Q)
		assert_false(game.list.is_visible_in_tree())

	await _table.next_phase(Phases.TALKS)
	for side: int in [CHEF, SPECTATOR]:
		assert_false(_play.game(side).list.is_visible_in_tree(), "it stays as they left it")


func test_it_list_02_play_24_the_other_keys() -> void:
	var game := await _open(CHEF)
	_key(CHEF, KEY_R)
	assert_true(game.card.visible)
	_key(CHEF, KEY_R)
	assert_false(game.card.visible)
	_key(CHEF, KEY_L)
	assert_true(game.log_panel.visible)
	_key(CHEF, KEY_R)
	assert_false(game.card.visible, "the log lies over it")
	_key(CHEF, KEY_L)
	assert_false(game.log_panel.visible)

	for side: int in [SPECTATOR, HOST]:
		await _open(side)
		_key(side, KEY_R)
		assert_false(_play.game(side).card.visible, "they have no role")
		_key(side, KEY_L)
		assert_true(_play.game(side).log_panel.visible)


func test_it_list_03_play_24_typing_in_a_note() -> void:
	var game := await _open(HOST)
	await _play.click(HOST, IMP)
	var note := _play.teller().note
	note.grab_focus()
	for letter: String in ["q", "r", "l"]:
		_key(HOST, OS.find_keycode_from_string(letter), {"unicode": letter.unicode_at(0)})
	assert_eq(note.text, "qrl")
	assert_false(game.log_panel.visible)
	note.release_focus()
	_key(HOST, KEY_L)
	assert_true(game.log_panel.visible)


func test_it_list_04_play_24_what_the_buttons_say() -> void:
	var game := await _open(CHEF)
	var hints := {
		game.role_button: "Role (R)\nLook at your role, or hide it",
		game.log_button: "Log (L)\nRead what has happened so far",
		game.players_button: "Players (Q)\nShow or hide the player list",
		game.menu_button: "Menu (Escape)\nChange the settings or leave the game",
		game.tools_button: "Tools\nAnnounce something, set phase lengths or end the game",
		game.undo_button: "Undo\nTake back the last step",
	}
	for button: Button in hints:
		assert_eq(button.get_tooltip(Vector2.ZERO), hints[button])
		assert_not_null(button.icon, hints[button])

	# Someone chose another key
	var changed := InputEventKey.new()
	changed.keycode = KEY_P
	InputMap.action_erase_events(InputActions.SHOW_PLAYERS)
	InputMap.action_add_event(InputActions.SHOW_PLAYERS, changed)
	assert_string_starts_with(game.players_button.get_tooltip(Vector2.ZERO), "Players (P)\n")
	_key(CHEF, KEY_P)
	assert_false(game.list.is_visible_in_tree())
	_key(CHEF, KEY_Q)
	assert_false(game.list.is_visible_in_tree())
	InputMap.action_erase_events(InputActions.SHOW_PLAYERS)
	assert_string_starts_with(game.players_button.get_tooltip(Vector2.ZERO), "Players\n")


func test_it_list_05_rule_12_at_night() -> void:
	var sleeping := [CHEF, SLAYER, SPECTATOR]
	for side: int in [POISONER, EMPATH] + sleeping:
		await _open(side)
		if side != SLAYER:
			_key(side, KEY_Q)
	await wait_process_frames(2)
	var before := sleeping.map(_screen)
	var game := _play.game(POISONER)
	await _table.send(HOST, RequestKinds.WAKE_NEXT)
	assert_true(game.list.is_visible_in_tree(), "they have to choose")
	assert_true(game.players_button.disabled)
	_key(POISONER, KEY_Q)
	assert_true(game.list.is_visible_in_tree())
	assert_eq(sleeping.map(_screen), before)

	assert_true(await _play.click(POISONER, CHEF))
	assert_true(await _play.press(game.player_panel.choose_button))
	assert_true(game.list.is_visible_in_tree(), "not sure yet")
	assert_true(await _play.sure(POISONER))
	assert_false(game.list.is_visible_in_tree())
	await _table.send_back()
	assert_true(game.list.is_visible_in_tree(), "they choose again")
	assert_eq(sleeping.map(_screen), before)
	await _play.click(POISONER, SLAYER)
	await _play.press(game.player_panel.choose_button)
	await _play.sure(POISONER)
	await _table.confirm()
	assert_false(game.list.is_visible_in_tree())
	assert_eq(sleeping.map(_screen), before)

	while _table.view(EMPATH).awake().is_empty():
		await _table.send(HOST, RequestKinds.WAKE_NEXT)
	assert_false(_play.game(EMPATH).list.is_visible_in_tree(), "they don't choose anyone")
	assert_eq(sleeping.map(_screen), before)


func test_it_list_06_play_10_nominating_and_claiming() -> void:
	var game := await _open(CHEF)
	var actions := _play.actions(CHEF)
	_key(CHEF, KEY_Q)
	await _table.next_phase(Phases.NOMINATIONS)
	assert_false(game.list.is_visible_in_tree(), "nobody has to nominate")
	for button: Button in [actions.nominate_button, actions.claim_button]:
		assert_true(await _play.press(button))
		assert_true(game.list.is_visible_in_tree(), button.text)
		_key(CHEF, KEY_Q)
		assert_true(game.list.is_visible_in_tree(), button.text)
		assert_true(await _play.press(actions.cancel_button))
		assert_false(game.list.is_visible_in_tree(), button.text)
		assert_false(game.players_button.disabled, button.text)

	assert_true(await _play.nominate(CHEF, IMP))
	assert_false(game.list.is_visible_in_tree())
	await _table.send_back()
	assert_false(game.list.is_visible_in_tree(), "they may do something else now")
	assert_true(await _play.shoot(CHEF, IMP))
	assert_false(game.list.is_visible_in_tree())


func test_it_list_07_play_13_the_end_of_the_game() -> void:
	for side: int in [CHEF, SPECTATOR]:
		await _open(side)
		_key(side, KEY_Q)
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	for side: int in [CHEF, SPECTATOR]:
		assert_true(_play.game(side).list.is_visible_in_tree(), "the roles are shown in it")
		_key(side, KEY_Q)
	await _table.send(HOST, RequestKinds.REVEAL_ROLES)
	for side: int in [CHEF, SPECTATOR]:
		assert_false(_play.game(side).list.is_visible_in_tree(), "they hid it themselves")


func test_it_list_08_play_24_windows_and_moving_between_buttons() -> void:
	var game := await _open(CHEF)
	for panel: Overlay in [game.menu, _play.windows[CHEF].settings_panel]:
		panel.open()
		await wait_process_frames(2)
		for keycode: Key in [KEY_Q, KEY_R, KEY_L]:
			_key(CHEF, keycode)
		_assert_untouched(game, panel.name)
		panel.hide()
	game.log_panel.open()
	_key(CHEF, KEY_Q)
	_assert_untouched(game, "the log")
	game.log_panel.hide()
	game.confirm.ask("Sure?", "Yes", func() -> void: pass)
	_key(CHEF, KEY_Q)
	_assert_untouched(game, "a question")
	game.confirm.hide()

	# Going from button to button still works, and doesn't get in the way of our keys
	assert_null(_focused(CHEF))
	_key(CHEF, KEY_TAB)
	assert_eq(_focused(CHEF), game.role_button)
	_key(CHEF, KEY_RIGHT)
	assert_eq(_focused(CHEF), game.log_button)
	_assert_untouched(game, "Tab and the arrow keys")
	_key(CHEF, KEY_Q)
	assert_false(game.list.is_visible_in_tree())


func test_it_list_09_play_24_the_storytellers_circle_stays() -> void:
	var game := await _open(HOST)
	assert_false(game.players_button.visible)
	_key(HOST, KEY_Q)
	assert_true(game.circle.is_visible_in_tree())
	assert_false(game.list.is_visible_in_tree())


func test_it_list_10_play_24_a_double_click_keeps_choosing() -> void:
	var game := await _open(CHEF)
	await _table.next_phase(Phases.NOMINATIONS)
	_key(CHEF, KEY_Q)
	await wait_process_frames(2)
	var actions := _play.actions(CHEF)
	for button: Button in [actions.nominate_button, actions.claim_button]:
		# The list returns after the first click, so everything moves under the mouse
		var place := button.get_global_rect().get_center()
		for is_second: bool in [false, true]:
			_click(CHEF, place, is_second)
			await wait_process_frames(2)
		assert_true(actions.is_choosing(), button.text)
		assert_eq(game.table.selection, [])
		await _play.press(actions.cancel_button)
		await wait_process_frames(2)


func test_it_list_11_play_24_everything_fits() -> void:
	for side: int in [CHEF, SPECTATOR]:
		var game := await _open(side)
		for is_hidden: bool in [false, true]:
			await wait_process_frames(2)
			assert_eq(game.list.is_visible_in_tree(), not is_hidden)
			assert_eq(game.size, Vector2(SCREEN))
			var needed := (game.get_node("Margin") as Control).get_combined_minimum_size()
			assert_lte(needed.x, float(SCREEN.x))
			assert_lte(needed.y, float(SCREEN.y))
			_key(side, KEY_Q)
		_key(side, KEY_Q)
		await wait_process_frames(2)
		assert_almost_eq(game.middle.get_global_rect().get_center().x, SCREEN.x / 2.0, 1.0)


## Opens the window of [param side] in the smallest size, where only it hears the keys.
func _open(side: int) -> GameScreen:
	var viewport: SubViewport = add_child_autofree(SubViewport.new())
	viewport.size = SCREEN
	_play.open(side)
	_play.windows[side].reparent(viewport)
	_play.game(side).card.hide()
	await wait_process_frames(2)
	return _play.game(side)


## Presses a key, and lets go. [param more] has other properties of the event.
func _key(side: int, keycode: Key, more := {}) -> void:
	for is_down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.pressed = is_down
		if is_down:
			for property: String in more:
				event.set(property, more[property])
		_play.windows[side].get_viewport().push_input(event)


func _click(side: int, place: Vector2, is_second: bool) -> void:
	for is_down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = is_down
		event.double_click = is_second and is_down
		event.position = place
		event.global_position = place
		_play.windows[side].get_viewport().push_input(event, true)


func _focused(side: int) -> Control:
	return _play.windows[side].get_viewport().gui_get_focus_owner()


## Everything that can be read, pressed or pointed at on the screen of [param side].
func _screen(side: int) -> Array:
	var out := []
	for control: Control in _play.windows[side].find_children("*", "Control", true, false):
		if control.is_visible_in_tree() and (control is Label or control is Button):
			var button := control as Button
			var is_disabled := button != null and button.disabled
			out.append([control.name, control.get("text"), is_disabled, control.get_global_rect()])
	return out


func _assert_untouched(game: GameScreen, about: String) -> void:
	assert_true(game.list.is_visible_in_tree(), about)
	assert_false(game.card.visible, about)
