extends GutTest
## IT-GAME-MENU, IT-SOUND: the menu during the game (MENU-02), and the sounds that call people to
## the screen. Side 0 is the host and the Storyteller.

const HOST := OnlineTable.HOST
const IMP := 1
const POISONER := 2
const EMPATH := 3
const SLAYER := 4
const CHEF := 5
const ROLE_IDS := [Roles.IMP, Roles.POISONER, Roles.EMPATH, Roles.SLAYER, Roles.CHEF]

var _table: OnlineTable
var _play: GameWindows
var _service: FakeService


func before_each() -> void:
	_table = add_child_autofree(OnlineTable.new())
	_play = add_child_autofree(GameWindows.new())
	_play.table = _table
	_service = FakeService.new()
	_table.new_transport = _service.transport
	await _table.open(ROLE_IDS.size())
	await _table.start_game(ROLE_IDS)


func after_each() -> void:
	await _table.close()


func test_it_game_menu_01_menu_02_settings_during_a_game() -> void:
	var game := _play.open(IMP)
	var settings := _play.windows[IMP].settings_panel
	await _play.press(game.menu_button)
	assert_true(await _play.press(game.menu.settings_button))
	assert_false(game.menu.visible)
	assert_true(settings.visible)
	settings.sounds_slider.value = 25.0
	assert_eq(_play.windows[IMP].settings.sounds_volume, 0.25)
	# The game goes on behind it
	await _table.next_phase(Phases.DAWN)
	assert_true(settings.visible)
	await _play.press(settings.back_button)
	assert_false(settings.visible)


func test_it_game_menu_02_leaving_asks_first() -> void:
	var game := _play.open(CHEF)
	await _play.press(game.menu_button)
	await _play.press(game.menu.leave_button)
	assert_false(_table.player(CHEF).departed)
	await _play.press(game.confirm.no_button)
	assert_eq(_table.view(CHEF).phase(), Phases.FIRST_NIGHT)
	await _play.press(game.menu_button)
	await _play.press(game.menu.leave_button)
	game.confirm.yes_button.pressed.emit()
	await _table.until(func() -> bool: return _play.windows[CHEF].menu.visible)
	assert_true(GameManager.player_by_id(_play.id(CHEF)).departed)
	assert_true(_play.windows[CHEF].menu.visible)
	await _table.settle()


func test_it_game_menu_03_escape_closes_the_top_one_first() -> void:
	var game := _play.open(HOST)
	_escape()
	assert_true(game.menu.visible)
	_escape()
	assert_false(game.menu.visible)
	for over: Overlay in [
		game.log_panel, game.tools, game.phase_lengths, _play.windows[HOST].settings_panel
	]:
		over.open()
		_escape()
		assert_false(over.visible, over.name)
		assert_false(game.menu.visible, over.name)
	game.confirm.ask("Sure?", "Yes", func() -> void: fail_test("Escape means no"))
	_escape()
	assert_false(game.confirm.visible)
	assert_false(game.menu.visible)

	# Not in the lobby
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	await _table.send(HOST, RequestKinds.BACK_TO_LOBBY)
	_escape()
	assert_false(game.menu.visible)


func test_it_game_menu_04_menu_02_escape_puts_the_role_card_away() -> void:
	var game := _play.open(IMP)
	await _play.press(game.role_button)
	assert_true(game.card.visible)
	_escape()
	assert_false(game.card.visible)
	assert_false(game.menu.visible)
	_escape()
	assert_true(game.menu.visible)


func test_it_game_menu_05_menu_02_escape_in_the_lobby_after_a_game() -> void:
	var game := _play.open(IMP)
	var lobby := _play.windows[IMP].lobby
	game.log_panel.open()
	game.confirm.ask("Sure?", "Yes", func() -> void: pass)
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	await _table.send(HOST, RequestKinds.BACK_TO_LOBBY)
	await _play.press(lobby.phases_button)
	assert_true(lobby.phase_lengths.visible)
	_escape()
	assert_false(lobby.phase_lengths.visible, "nothing of the game is in the way")


func test_it_game_menu_06_menu_02_escape_while_reconnecting() -> void:
	var game := _play.open(SLAYER)
	await _lose_connection()
	_escape()
	assert_false(game.menu.visible, "it would open behind the message")


func test_it_sound_01_rule_12_only_whoever_wakes_hears_it() -> void:
	for side: int in [HOST, POISONER, EMPATH, SLAYER]:
		_play.open(side)
		assert_eq(_heard(side), [], "opening the game is quiet")
	await _table.send(HOST, RequestKinds.WAKE_NEXT)
	assert_eq(_heard(POISONER), ["Awake"])
	await _table.act(POISONER, RequestKinds.PICK, {"targets": [_table.id(IMP)]})
	assert_eq(_heard(POISONER), [], "once")
	for side: int in [HOST, EMPATH, SLAYER]:
		assert_eq(_heard(side), [])
	while _table.view(EMPATH).awake().is_empty():
		await _table.send(HOST, RequestKinds.WAKE_NEXT)
	assert_eq(_heard(EMPATH), ["Awake"])
	assert_eq(_heard(POISONER), [])


func test_it_sound_02_by_day_everyone_hears_it() -> void:
	var everyone := [HOST, POISONER, SLAYER]
	for side: int in everyone:
		_play.open(side)
	await _table.next_phase(Phases.NOMINATIONS)
	for side: int in everyone:
		_heard(side)
	await _table.send(IMP, RequestKinds.NOMINATE, {"target": _table.id(CHEF)})
	for side: int in everyone:
		assert_eq(_heard(side), [], "not until it's allowed")
	await _table.confirm()
	for side: int in everyone:
		assert_eq(_heard(side), ["Nomination"])
	await _table.send(HOST, RequestKinds.ANNOUNCE, {"announcement": Announcements.QUIET})
	for side: int in everyone:
		assert_eq(_heard(side), ["Announcement"])
	await _table.send(HOST, RequestKinds.NEXT_PHASE)
	for side: int in everyone:
		assert_eq(_heard(side), [])
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	for side: int in everyone:
		assert_eq(_heard(side), ["End"])
	await _table.send(HOST, RequestKinds.REVEAL_ROLES)
	for side: int in everyone:
		assert_eq(_heard(side), [])


func test_it_sound_03_st_03_time_is_up() -> void:
	_play.open(SLAYER)
	await _table.next_phase(Phases.TALKS)
	_heard(SLAYER)
	for i in 2:
		GameManager.timer.start(0.05)
		await _table.send(HOST, RequestKinds.RAISE_HAND)
		await _table.send(HOST, RequestKinds.PAUSE_TIMER, {"is_paused": false})
		await wait_seconds(0.15)
		assert_eq(_heard(SLAYER), ["TimeUp"])
		await wait_seconds(0.1)
		assert_eq(_heard(SLAYER), [], "once")
	# Moving on in time is quiet
	await _table.send(HOST, RequestKinds.RESTART_TIMER)
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.next_phase(Phases.DUSK)
	assert_eq(_heard(SLAYER), [])


func test_it_sound_04_net_11_returning_is_quiet() -> void:
	_play.open(SLAYER)
	await _table.next_phase(Phases.TALKS)
	await _table.send(HOST, RequestKinds.ANNOUNCE, {"announcement": Announcements.QUIET})
	await _table.drop(SLAYER)
	_heard(SLAYER)
	await _table.bring_back(SLAYER)
	assert_true(_play.game(SLAYER).visible)
	assert_eq(_heard(SLAYER), [], "that announcement is old")


func test_it_sound_05_net_11_what_happened_meanwhile_is_quiet() -> void:
	_play.open(SLAYER)
	await _table.next_phase(Phases.TALKS)
	_heard(SLAYER)

	# Their internet fails for a moment, so the game finds the way back by itself
	var member := _table.host_room().member_by_id(_play.id(SLAYER))
	var transport: FakeService.FakeTransport = _table.sides[SLAYER]._transport
	_table.sides[SLAYER]._on_host_lost()
	_table.sides[SLAYER].multiplayer.multiplayer_peer.close()
	await _table.until(func() -> bool: return not member.is_online)
	assert_true(_play.windows[SLAYER].reconnecting.visible)
	await _table.send(HOST, RequestKinds.ANNOUNCE, {"announcement": Announcements.QUIET})
	_service.order.erase(transport)
	_service.bring_back(transport)
	await _table.until(func() -> bool: return _table.id(SLAYER) != &"")
	await _table.settle()
	assert_false(_play.windows[SLAYER].reconnecting.visible)
	assert_eq(_heard(SLAYER), [], "that was while they were gone")
	await _table.send(HOST, RequestKinds.ANNOUNCE, {"announcement": Announcements.BREAK})
	assert_eq(_heard(SLAYER), ["Announcement"], "but this is new")


func test_it_sound_06_net_11_a_long_log_is_quiet_too() -> void:
	_play.open(SLAYER)
	await _table.next_phase(Phases.TALKS)
	for i in ViewSender.LOG_PART:
		await _table.send(HOST, RequestKinds.ANNOUNCE, {"announcement": Announcements.QUIET})
	await _table.drop(SLAYER)
	_heard(SLAYER)
	await _table.bring_back(SLAYER)
	assert_gt(_table.view(SLAYER).log_entries.size(), ViewSender.LOG_PART)
	assert_eq(_heard(SLAYER), [], "it comes in more than one part")


func test_it_sound_07_leaving_before_time_is_up() -> void:
	_play.open(SLAYER)
	await _table.next_phase(Phases.TALKS)
	_heard(SLAYER)
	GameManager.timer.start(0.5)
	await _table.send(HOST, RequestKinds.PAUSE_TIMER, {"is_paused": false})
	_table.sides[SLAYER].leave_room()
	await _table.until(func() -> bool: return _play.windows[SLAYER].menu.visible)
	await wait_seconds(0.7)
	assert_eq(_heard(SLAYER), [], "that game is none of their business anymore")


func test_it_sound_08_st_13_undo_back_to_when_time_was_up() -> void:
	_play.open(SLAYER)
	await _table.next_phase(Phases.TALKS)
	GameManager.timer.start(0.05)
	await _table.send(HOST, RequestKinds.PAUSE_TIMER, {"is_paused": false})
	await wait_seconds(0.15)
	assert_eq(_heard(SLAYER), ["TimeUp"])
	await _table.send(HOST, RequestKinds.NEXT_PHASE)
	await wait_process_frames(2)
	await _table.send(HOST, RequestKinds.UNDO)
	await wait_process_frames(2)
	assert_eq(_table.view(SLAYER).phase(), Phases.TALKS)
	assert_eq(_table.view(SLAYER).time_left(), 0.0)
	assert_eq(_heard(SLAYER), [], "they have heard it")


func test_it_sound_09_rule_12_announcements_at_night() -> void:
	for side: int in [HOST, POISONER, EMPATH]:
		_play.open(side)
	await _table.send(HOST, RequestKinds.WAKE_NEXT)
	assert_eq(_heard(POISONER), ["Awake"])
	await _table.send(HOST, RequestKinds.ANNOUNCE, {"announcement": Announcements.QUIET})
	assert_eq(_heard(POISONER), ["Announcement"], "they are awake")
	for side: int in [HOST, EMPATH]:
		assert_eq(_heard(side), [])
	# Nor is it made up for in the morning
	await _table.next_phase(Phases.DAWN)
	assert_eq(_heard(EMPATH), [])


func test_it_sound_10_st_15_revealing_every_role_is_quiet() -> void:
	_play.open(SLAYER)
	await _table.next_phase(Phases.TALKS)
	# So many that some part of the log ends with one, when all of it is sent again
	for i in ViewSender.LOG_PART * 2:
		await _table.send(HOST, RequestKinds.ANNOUNCE, {"announcement": Announcements.QUIET})
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	_heard(SLAYER)
	await _table.send(HOST, RequestKinds.REVEAL_ROLES)
	assert_eq(_heard(SLAYER), [], "that was said long ago")


func test_it_sound_11_net_13_time_runs_out_while_reconnecting() -> void:
	_play.open(SLAYER)
	await _table.next_phase(Phases.TALKS)
	_heard(SLAYER)
	GameManager.timer.start(0.5)
	await _table.send(HOST, RequestKinds.PAUSE_TIMER, {"is_paused": false})
	await _lose_connection()
	await wait_seconds(0.7)
	assert_eq(_table.view(SLAYER).time_left(), 0.0)
	assert_eq(_heard(SLAYER), [], "the time may have changed meanwhile")


func test_it_sound_12_rule_25_a_tie_clears_the_block() -> void:
	var everyone := [HOST, POISONER, SLAYER]
	for side: int in everyone:
		_play.open(side)
	await _table.vote(IMP, CHEF, [IMP, POISONER, SLAYER])
	for side: int in everyone:
		_heard(side)
	await _table.vote(CHEF, IMP, [CHEF, POISONER, SLAYER])
	for side: int in everyone:
		assert_eq(_heard(side), ["Nomination", "Tie"])
	# The same count again saves nobody
	await _table.vote(SLAYER, POISONER, [CHEF, POISONER, SLAYER])
	for side: int in everyone:
		assert_eq(_heard(side), ["Nomination"])
	await _table.send(HOST, RequestKinds.UNDO)
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	for side: int in everyone:
		_heard(side)
	await _table.send(HOST, RequestKinds.REVEAL_ROLES)
	for side: int in everyone:
		assert_eq(_heard(side), [], "it's an old tie")


## The internet of the Slayer fails, so they see that the game is reconnecting.
func _lose_connection() -> void:
	var member := _table.host_room().member_by_id(_play.id(SLAYER))
	_table.sides[SLAYER]._on_host_lost()
	_table.sides[SLAYER].multiplayer.multiplayer_peer.close()
	await _table.until(func() -> bool: return not member.is_online)
	assert_true(_play.windows[SLAYER].reconnecting.visible)


## Which sounds started on [param side] since the last time we asked.
func _heard(side: int) -> Array:
	var out := []
	for player: AudioStreamPlayer in _play.game(side).sounds.get_children():
		assert_eq(player.bus, AudioBuses.SOUNDS)
		if player.playing:
			out.append(String(player.name))
			player.stop()
	return out


func _escape() -> void:
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	get_viewport().push_input(escape)
