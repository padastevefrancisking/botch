# gdlint:disable=max-public-methods
extends GutTest
## IT-LOB: the main menu, the lobby and the way into the game, used through their buttons. Side 0
## creates the room, so it's the host and the Storyteller at first.

const HOST := OnlineTable.HOST
const FIVE := [Roles.IMP, Roles.POISONER, Roles.MONK, Roles.UNDERTAKER, Roles.SLAYER]
const MAIN := preload("res://scenes/main.tscn")
## The size at which each pixel of a font is one pixel on screen.
const FONT_SIZES := {"m5x7": 16, "Jacquard 12": 21, "Jacquard 24": 43}

var _table: OnlineTable
var _service: FakeService
var _settings: Array[Settings] = []


func before_each() -> void:
	_service = FakeService.new()
	_table = add_child_autofree(OnlineTable.new())
	_table.new_transport = _service.transport


func after_each() -> void:
	await _table.close()
	for settings in _settings:
		DirAccess.remove_absolute(settings.path)
	_settings.clear()


func test_it_lob_01_net_01_create_and_join_with_a_typed_code() -> void:
	var first := _open_window(_table._add_side())
	assert_true(first.menu.create_button.disabled, "no name yet")
	_type(first.menu.name_edit, "Ana")
	first.menu.create_button.pressed.emit()
	assert_true(first.lobby.visible)
	assert_eq(first.lobby.code_label.text, FakeService.CODE)

	var second := _open_window(_table._add_side())
	_type(second.menu.name_edit, "Ben")
	assert_true(second.menu.join_button.disabled, "no code yet")
	_type(second.menu.code_edit, " %s " % FakeService.CODE.to_lower())
	second.menu.join_button.pressed.emit()
	await _table.until(func() -> bool: return second.lobby.visible)
	await _table.settle()
	for window: Main in [first, second]:
		assert_eq(_names(window.lobby.storyteller), ["Ana"])
		assert_eq(_names(window.lobby.players), ["Ben"])


func test_it_lob_02_net_01_wrong_code() -> void:
	await _table.open(0)
	var menu := _open_window(_table._add_side()).menu
	_type(menu.name_edit, "Ben")
	_type(menu.code_edit, "WRONG2")
	menu.join_button.pressed.emit()
	await _table.until(func() -> bool: return not menu.is_connecting())
	assert_true(menu.is_visible_in_tree())
	assert_eq(menu.message.text, Messages.REFUSED[RefuseReasons.ROOM_NOT_FOUND])
	assert_false(menu.join_button.disabled, "can try again")
	assert_eq(menu.name_edit.text, "Ben")


func test_it_lob_03_net_09_full_room() -> void:
	await _table.open(0)
	_fill_room(RoomLimits.PLAYERS + RoomLimits.SPECTATORS + 1)

	var network := _table._add_side()
	var menu := _open_window(network).menu
	_type(menu.name_edit, "Ben")
	_type(menu.code_edit, FakeService.CODE)
	menu.join_button.pressed.emit()
	await _table.until(func() -> bool: return not menu.is_connecting())
	assert_eq(menu.message.text, Messages.REFUSED[RefuseReasons.ROOM_FULL])
	assert_eq(network.get_child_count(), 0, "the connection is closed")


func test_it_lob_04_lob_03_start_waits_for_players_and_roles() -> void:
	await _table.open(4)
	var window := _open_window(_table.sides[HOST])
	var lobby := window.lobby
	assert_true(lobby.start_button.disabled)
	assert_true(lobby.deal_button.disabled)
	assert_eq(lobby.status.text, "1 more player is needed.")

	await _table.join("P5")
	assert_true(lobby.start_button.disabled)
	assert_eq(lobby.status.text, "Give out the roles first.")
	lobby.deal_button.pressed.emit()
	assert_false(lobby.start_button.disabled)
	assert_eq(lobby.status.text, "")
	lobby.start_button.pressed.emit()
	assert_true(window.game.visible)
	assert_false(lobby.visible)


func test_it_lob_05_lob_04_someone_joins_or_leaves_after_dealing() -> void:
	await _table.open(5)
	var lobby := _open_window(_table.sides[HOST]).lobby
	lobby.deal_button.pressed.emit()
	await _table.join("P6")
	assert_true(lobby.start_button.disabled)
	assert_eq(lobby.status.text, "P6 has no role yet.")

	# Without the Imp. If an Outsider left, the rest could still be right for 5
	lobby.deal_button.pressed.emit()
	var data := {"member": _table.id(1), "role": Roles.IMP}
	await _table.send(HOST, RequestKinds.ASSIGN_ROLE, data)
	assert_false(lobby.start_button.disabled)
	await _table.send(1, RequestKinds.LEAVE_SEAT)
	assert_true(lobby.start_button.disabled)


func test_it_lob_06_lob_02_playing_host_never_sees_the_roles() -> void:
	await _table.open(5)
	var host := _open_window(_table.sides[HOST]).lobby
	var other := _open_window(_table.sides[1]).lobby
	assert_eq(other.host_notice.text, "")
	assert_false(other.start_button.visible)

	await _give(host, 1)
	assert_eq(host.host_notice.text, LobbyScreen.PLAYING_HOST)
	assert_eq(other.host_notice.text, LobbyScreen.PLAYING_HOST)
	assert_false(host.start_button.visible)

	other.deal_button.pressed.emit()
	await _table.settle()
	assert_false(other.start_button.disabled)
	assert_eq(_roles(other).size(), 5)
	assert_eq(_roles(host), [])
	assert_eq(host.status.text, "Waiting for P1 to start the game.")


func test_it_lob_07_lob_02_storyteller_leaves() -> void:
	await _table.open(6)
	var host := _open_window(_table.sides[HOST]).lobby
	var other := _open_window(_table.sides[2]).lobby
	await _give(host, 1)
	_table.sides[1].leave_room()
	await _table.until(func() -> bool: return _table.id(1) == &"")
	await _table.settle()
	for lobby: LobbyScreen in [host, other]:
		assert_eq(lobby.status.text, "The host has to choose a Storyteller.")
	assert_true(other.players.row(_table.id(3)).disabled)
	await _give(host, 3)
	assert_eq(_names(other.storyteller), ["P3"])


func test_it_lob_08_net_08_host_leaves_the_lobby() -> void:
	await _table.open(2)
	var host := _open_window(_table.sides[HOST])
	var next := _open_window(_table.sides[1])
	host.lobby.leave_button.pressed.emit()
	assert_true(host.menu.visible)
	await _table.until_hosted_by(1, [2])
	assert_true(next.lobby.visible)
	await _give(next.lobby, 2)
	assert_eq(_names(next.lobby.storyteller), ["P2"])


func test_it_lob_52_net_14_host_is_told_that_the_room_is_closed() -> void:
	await _table.open(5)
	var host := _open_window(_table.sides[HOST])
	var other := _open_window(_table.sides[1])
	_table.sides[HOST]._transport.closed.emit()
	_table.sides[1]._transport.closed.emit()
	assert_eq(host.lobby.host_notice.text, LobbyScreen.ROOM_CLOSED)
	assert_eq(other.lobby.host_notice.text, "", "only the host is told")

	# It stays during a game and after it
	await _table.start_game(FIVE)
	await _table.next_phase(Phases.DAWN)
	assert_eq(host.game.message.text, GameScreen.ROOM_CLOSED)
	assert_eq(other.game.message.text, "")
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.GOOD})
	await _table.send(HOST, RequestKinds.BACK_TO_LOBBY)
	assert_eq(host.lobby.host_notice.text, LobbyScreen.ROOM_CLOSED)


func test_it_menu_12_net_16_only_a_host_in_a_browser_is_warned() -> void:
	await _table.open(2)
	var host := _open_window(_table.sides[HOST]).lobby
	var next := _open_window(_table.sides[1]).lobby
	assert_eq(host.host_notice.text, LobbyScreen.ONE_FOR_ALL, "not in a browser")

	next.is_in_browser = true
	next.refresh()
	assert_eq(next.host_notice.text, "", "not the host")

	# It also says what the usual tip does, as there is only space for one
	host.is_in_browser = true
	host.refresh()
	assert_eq(host.host_notice.text, LobbyScreen.BROWSER_HOST)

	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(1, [2])
	assert_string_contains(next.host_notice.text, LobbyScreen.BROWSER_HOST)
	assert_string_contains(next.host_notice.text, LobbyScreen.PLAYING_HOST)


func test_it_lob_09_net_11_connection_lost_mid_game() -> void:
	await _table.open(5)
	await _table.start_game(FIVE)
	var window := _open_window(_table.sides[3])
	var member := _table.host_room().member_by_id(_table.id(3))
	_table.sides[3]._on_host_lost()
	assert_true(window.reconnecting.visible)

	# They close the game, open it again, and go back
	_table.sides[3].stop_connecting()
	await _table.until(func() -> bool: return not member.is_online)
	window.queue_free()
	window = _open_window(_table.sides[3])
	assert_true(window.menu.return_button.visible)
	window.menu.return_button.pressed.emit()
	await _table.until(func() -> bool: return _table.id(3) != &"")
	await _table.settle()
	assert_true(window.game.visible)
	assert_eq(window.game.card.role_label.text, "You are the Monk")


func test_it_lob_10_net_11_cancelling_keeps_the_way_back() -> void:
	await _table.open(1)
	await _table.drop(1)
	var menu := _open_window(_table.sides[1]).menu
	menu.return_button.pressed.emit()
	assert_true(menu.create_button.disabled)
	menu.cancel_button.pressed.emit()
	assert_true(menu.return_button.visible)
	assert_eq(menu.message.text, "")


func test_it_conn_25_net_11_typing_the_code_after_a_drop() -> void:
	await _table.open(5)
	await _table.start_game(FIVE)
	var id := _table.id(3)
	await _table.drop(3)
	var window := _open_window(_table.sides[3])
	# The room service reads it with spaces and dashes too
	_join_by_code(window.menu, "Someone", " abc-2 34")
	assert_true(window.menu.confirm.visible)
	assert_string_contains(window.menu.confirm.question.text, "P3")
	assert_eq(_table.sides[3].get_child_count(), 0, "nothing happens before they answer")

	window.menu.confirm.yes_button.pressed.emit()
	await _table.until(func() -> bool: return _table.id(3) != &"")
	await _table.settle()
	assert_eq(_table.id(3), id)
	assert_eq(window.game.card.role_label.text, "You are the Monk")
	assert_eq(_table.host_room().members.size(), 6, "one person, not two")


func test_it_lob_48_net_11_joining_as_someone_new() -> void:
	# Two copies of the game on one computer remember the same room
	await _table.open(5)
	await _table.start_game(FIVE)
	var second := _table._add_side()
	second.saved.path = _table.sides[3].saved.path
	var window := _open_window(second)
	_join_by_code(window.menu, "Ben")
	window.menu.confirm.no_button.pressed.emit()
	await _table.until(func() -> bool: return second.my_id != &"")
	await _table.settle()

	assert_ne(second.my_id, _table.id(3))
	assert_eq(second.room.member_by_id(second.my_id).display_name, "Ben")
	assert_eq(second.view.role_id(), &"")
	assert_true(_table.host_room().member_by_id(_table.id(3)).is_online, "the first one stays")


func test_it_lob_45_net_11_back_to_the_menu_while_reconnecting() -> void:
	await _table.open(5)
	await _table.start_game(FIVE)
	var window := _open_window(_table.sides[3])
	var member := _table.host_room().member_by_id(_table.id(3))
	_table.sides[3]._on_host_lost()
	window.back_button.pressed.emit()
	await _table.until(func() -> bool: return not member.is_online)
	assert_true(window.menu.is_visible_in_tree())
	assert_false(window.reconnecting.visible)
	assert_true(window.menu.return_button.visible)

	window.menu.return_button.pressed.emit()
	await _table.until(func() -> bool: return _table.id(3) != &"")
	await _table.settle()
	assert_eq(_table.id(3), member.id)
	assert_eq(window.game.card.role_label.text, "You are the Monk")


func test_it_conn_30_net_08_a_replaced_host_waits_to_be_let_in() -> void:
	await _table.open(5)
	await _table.start_game(FIVE)
	var window := _open_window(_table.sides[HOST])
	var old_host := _service.order[0]
	_service.lose([old_host])
	await _table.until(_table.sides[1].is_host)
	assert_false(window.reconnecting.visible, "they haven't noticed yet")

	_service.bring_back(old_host)
	assert_true(window.reconnecting.visible)
	await _table.until_hosted_by(1, [HOST, 2, 3, 4, 5])
	assert_false(window.reconnecting.visible)
	assert_true(window.lobby.visible)


func test_it_lob_11_rule_08_drunk_sees_the_shown_role() -> void:
	await _table.open(6)
	var game := _open_window(_table.sides[HOST]).game
	var drunk := _open_window(_table.sides[6]).game
	await _table.start_game(FIVE + [Roles.DRUNK], false)
	assert_false(drunk.card.visible)
	assert_false(drunk.storyteller_panel.visible)

	while game.storyteller_panel.question.visible:
		game.storyteller_panel.question.confirm_button.pressed.emit()
	await _table.settle()
	var shown := _table.player(6).shown_role
	assert_ne(shown.id, Roles.DRUNK)
	assert_eq(drunk.card.role_label.text, "You are the %s" % shown.display_name)


func test_it_lob_12_net_08_told_why_the_game_stopped() -> void:
	await _table.open(5)
	await _table.start_game(FIVE)
	var windows := [_open_window(_table.sides[1]), _open_window(_table.sides[2])]
	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(1, [2, 3, 4, 5])
	for window: Main in windows:
		assert_true(window.lobby.visible)
		assert_eq(window.lobby.message.text, Messages.STOPPED[StopReasons.HOST_LEFT])


func test_it_lob_13_every_reason_has_a_message() -> void:
	var reasons: Dictionary = (RefuseReasons as GDScript).get_script_constant_map()
	for reason: StringName in reasons.values():
		assert_true(reason == RefuseReasons.NONE or Messages.REFUSED.has(reason), reason)
	for reason: StringName in (StopReasons as GDScript).get_script_constant_map().values():
		assert_true(Messages.STOPPED.has(reason), reason)


func test_it_lob_18_lob_02_stepping_down_takes_the_roles_back() -> void:
	await _table.open(5)
	var lobby := _open_window(_table.sides[HOST]).lobby
	lobby.deal_button.pressed.emit()
	assert_eq(_roles(lobby).size(), 5)
	await _table.send(HOST, RequestKinds.TAKE_SEAT)
	assert_eq(_table.host_room().storyteller_id, &"")
	assert_eq(_table.host_room().game_setup.roles(), [])
	assert_eq(_roles(lobby), [])


func test_it_lob_19_lob_01_rows_stay_when_someone_joins() -> void:
	await _table.open(2)
	var lobby := _open_window(_table.sides[HOST]).lobby
	var row := lobby.players.row(_table.id(1))
	await _table.join("P3")
	assert_same(lobby.players.row(_table.id(1)), row, "or a press would be lost")
	assert_eq(_names(lobby.players), ["P1", "P2", "P3"])


func test_it_lob_28_lob_02_storyteller_hands_over_themselves() -> void:
	await _table.open(5)
	var host := _open_window(_table.sides[HOST]).lobby
	var teller := _open_window(_table.sides[2]).lobby
	await _give(host, 2)
	await _give(teller, 4)
	assert_eq(_table.host_room().storyteller_id, _table.id(4))
	var to_self := {"member": _table.id(1)}
	var reason := await _table.send(1, RequestKinds.GIVE_STORYTELLER, to_self)
	assert_eq(reason, RefuseReasons.NOT_ALLOWED)


func test_it_lob_29_lob_02_swapping_with_a_player() -> void:
	await _table.open(5)
	await _assert_swap(HOST, 3)

	_fill_room(RoomLimits.PLAYERS + 1)
	assert_false(_table.host_room().can_sit(), "every seat is taken")
	await _assert_swap(3, 4)


func test_it_lob_30_lob_02_swapping_with_a_spectator() -> void:
	await _table.open(6)
	await _table.send(6, RequestKinds.LEAVE_SEAT)
	var lobby := _open_window(_table.sides[HOST]).lobby
	await _give(lobby, 6)
	assert_eq(_names(lobby.storyteller), ["P6"])
	assert_eq(_names(lobby.spectators), ["P0"])
	assert_eq(_names(lobby.players), ["P1", "P2", "P3", "P4", "P5"])

	# Also when nobody else could join
	_fill_room(RoomLimits.PLAYERS + RoomLimits.SPECTATORS + 1)
	await _table.send(6, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(HOST)})
	assert_eq(_names(lobby.storyteller), ["P0"])
	assert_eq(lobby.spectators.rows().size(), RoomLimits.SPECTATORS)
	assert_has(_names(lobby.spectators), "P6")


func test_it_lob_34_net_07_nothing_carries_over_to_the_new_storyteller() -> void:
	await _table.open(6)
	var host := _open_window(_table.sides[HOST]).lobby
	var next := _open_window(_table.sides[2]).lobby
	host.deal_button.pressed.emit()
	await _table.settle()
	_table.seen[2].clear()

	# It asks first, as the roles are lost
	host.players.row(_table.id(2)).pressed.emit()
	host.give_button.pressed.emit()
	assert_true(host.confirm.visible)
	host.confirm.no_button.pressed.emit()
	assert_eq(_table.host_room().game_setup.roles().size(), 6, "changed their mind")
	host.give_button.pressed.emit()
	host.confirm.yes_button.pressed.emit()
	await _table.settle()
	assert_eq(_table.host_room().storyteller_id, _table.id(2))
	assert_false(var_to_str(_table.seen[2]).contains("ROLE_"))
	assert_eq(_roles(next), [])
	assert_eq(_roles(host), [])
	assert_eq(_table.view(HOST).setup_roles(), {})


func test_it_lob_35_lob_02_handing_over_to_nobody() -> void:
	await _table.open(5)
	await _table.send(HOST, RequestKinds.RANDOM_ROLES)
	var gone := _table.id(5)
	var to_self := {"member": _table.id(HOST)}
	assert_eq(
		await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, to_self), RefuseReasons.NOT_NOW
	)
	assert_eq(_table.host_room().game_setup.roles().size(), 5)

	var lobby := _open_window(_table.sides[HOST]).lobby
	lobby.players.row(gone).pressed.emit()
	assert_true(lobby.chosen_panel.visible)
	_table.sides[5].leave_room()
	await _table.until(func() -> bool: return _table.host_room().members.size() == 5)
	assert_false(lobby.chosen_panel.visible, "there is nobody to give it to")
	assert_eq(
		await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, {"member": gone}),
		RefuseReasons.BAD_REQUEST
	)
	assert_eq(_table.host_room().storyteller_id, _table.id(HOST))


func test_it_lob_36_lob_02_storyteller_drops_in_the_lobby() -> void:
	await _table.open(6)
	var host := _open_window(_table.sides[HOST]).lobby
	await _give(host, 2)
	await _table.send(2, RequestKinds.RANDOM_ROLES)
	await _table.drop(2)
	assert_eq(host.status.text, "The host has to choose a Storyteller.")
	assert_eq(_table.host_room().game_setup.roles(), [])

	await _table.bring_back(2)
	assert_eq(_names(host.players).back(), "P2", "an ordinary player now")
	assert_eq(_names(host.storyteller), [])


func test_it_lob_49_lob_03_who_the_start_waits_for() -> void:
	await _table.open(6)
	await _table.send(6, RequestKinds.LEAVE_SEAT)
	await _table.send(HOST, RequestKinds.RANDOM_ROLES)
	var lobby := _open_window(_table.sides[HOST]).lobby
	await _table.drop(6)
	assert_eq(lobby.status.text, "", "they only watch")
	assert_false(lobby.start_button.disabled)

	await _table.drop(2)
	assert_eq(lobby.status.text, "Waiting for P2 to reconnect.")
	assert_true(lobby.start_button.disabled)
	lobby.players.rows()[1].pressed.emit()
	assert_true(lobby.give_button.disabled, "nobody away can be the Storyteller")


func test_it_lob_37_net_13_storyteller_drops_in_a_game() -> void:
	await _table.open(6)
	await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(6)})
	var host := _open_window(_table.sides[HOST]).game
	var player := _open_window(_table.sides[2]).game
	await _table.send(6, RequestKinds.RANDOM_ROLES)
	assert_eq(await _table.send(6, RequestKinds.START_GAME), RefuseReasons.NONE)
	await _table.confirm_all()
	assert_eq(host.message.text, "")

	await _table.drop(6)
	for game: GameScreen in [host, player]:
		assert_string_contains(game.message.text, "Waiting for them to return")
	assert_false(player.lobby_button.visible)
	await _table.bring_back(6)
	assert_eq(player.message.text, "")
	assert_false(host.lobby_button.visible)

	await _table.drop(6)
	host.lobby_button.pressed.emit()
	assert_true(_table.host_room().is_playing, "it asks first")
	host.confirm.yes_button.pressed.emit()
	await _table.settle()
	assert_false(_table.sides[2].room.is_playing)


func test_it_conn_32_net_13_storyteller_leaves_a_game_on_purpose() -> void:
	await _start_with_other_storyteller()
	var host := _open_window(_table.sides[HOST]).game
	var player := _open_window(_table.sides[2]).game
	_table.sides[6].leave_room()
	await _table.until(func() -> bool: return _table.host_room().storyteller_id == &"")
	await _table.settle()
	for game: GameScreen in [host, player]:
		assert_eq(game.message.text, GameScreen.STORYTELLER_LEFT)
	assert_false(player.lobby_button.visible)

	host.lobby_button.pressed.emit()
	assert_eq(host.confirm.question.text, "End the game without a winner?")
	host.confirm.yes_button.pressed.emit()
	await _table.settle()
	assert_false(_table.sides[2].room.is_playing)


func test_it_lob_50_play_13_storyteller_is_gone_after_someone_won() -> void:
	await _start_with_other_storyteller()
	var host := _open_window(_table.sides[HOST]).game
	await _table.send(6, RequestKinds.DECLARE_WINNER, {"winner": Winners.GOOD})
	await _table.drop(6)
	assert_eq(host.lobby_button.text, "Back to the lobby")
	host.lobby_button.pressed.emit()
	assert_eq(host.confirm.question.text, "Go back before every role is shown?")
	host.confirm.no_button.pressed.emit()

	await _table.bring_back(6)
	_table.sides[6].leave_room()
	await _table.until(func() -> bool: return _table.host_room().storyteller_id == &"")
	await _table.settle()
	assert_eq(host.message.text, GameScreen.STORYTELLER_LEFT_AT_THE_END)
	assert_eq(host.lobby_button.text, "Back to the lobby")
	assert_eq(host.player_panel.prompt.text, "", "nobody is about to show the roles")


func test_it_lob_51_net_13_storyteller_returns_while_the_host_is_asked() -> void:
	await _start_with_other_storyteller()
	var host := _open_window(_table.sides[HOST]).game
	await _table.drop(6)
	host.lobby_button.pressed.emit()
	await _table.settle()
	assert_true(host.confirm.visible)
	await _table.bring_back(6)
	assert_false(host.confirm.visible, "the game goes on")


func test_it_lob_53_net_14_storyteller_drops_from_a_closed_room() -> void:
	await _start_with_other_storyteller()
	var host := _open_window(_table.sides[HOST]).game
	_table.sides[HOST]._transport.closed.emit()
	await _table.drop(6)
	assert_eq(host.message.text, GameScreen.STORYTELLER_LEFT, "they can't return")
	assert_eq(host.lobby_button.text, "End the game")
	assert_true(host.lobby_button.visible)


func test_it_lob_47_net_11_marked_as_gone_then_returns() -> void:
	await _table.open(5)
	await _table.start_game(FIVE)
	var game := _open_window(_table.sides[3]).game
	assert_eq(game.status_label.text, "")
	var gone := {"member": _table.id(3)}
	await _table.drop(3)
	await _table.send(HOST, RequestKinds.MARK_GONE, gone)
	await _table.bring_back(3)
	assert_eq(game.status_label.text, "You are watching.")
	assert_true(game.status_label.visible)


func test_it_menu_04_menu_01_fonts() -> void:
	var theme: Theme = load("res://scenes/ui/theme.tres")
	for type in theme.get_type_list():
		# A type without its own font or size uses the default
		var font := theme.default_font
		if theme.has_font("font", type):
			font = theme.get_font("font", type)
		var size := theme.default_font_size
		if theme.has_font_size("font_size", type):
			size = theme.get_font_size("font_size", type)
		assert_eq(size % int(FONT_SIZES[font.get_font_name()]), 0, "%s would be uneven" % type)
		for letter: String in "éñüÉÑÜ":
			assert_true(font.has_char(letter.unicode_at(0)), "%s in %s" % [letter, type])


func test_it_menu_05_every_slot_is_filled() -> void:
	var paths := ["res://scenes/main.tscn"]
	for folder: String in ["res://scenes/ui/", "res://scenes/ui/game/"]:
		for file in DirAccess.get_files_at(folder):
			if file.get_extension() == "tscn":
				paths.append(folder + file)
	assert_gt(paths.size(), 5)

	for path: String in paths:
		var root: Node = (load(path) as PackedScene).instantiate()
		for property in root.get_property_list():
			var is_slot: bool = property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE
			if is_slot and property["usage"] & PROPERTY_USAGE_EDITOR:
				if property["type"] == TYPE_ARRAY:
					var slots: Array = root.get(property["name"])
					assert_false(slots.is_empty() or slots.has(null), path + " " + property["name"])
				if property["type"] == TYPE_OBJECT:
					assert_not_null(root.get(property["name"]), path + " " + property["name"])
		root.free()


func _start_with_other_storyteller() -> void:
	await _table.open(6)
	await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(6)})
	await _table.send(6, RequestKinds.RANDOM_ROLES)
	assert_eq(await _table.send(6, RequestKinds.START_GAME), RefuseReasons.NONE)
	await _table.confirm_all()


## The Storyteller on side [param from] gives it to the player on side [param to].
func _assert_swap(from: int, to: int) -> void:
	var expected := _seated(HOST)
	expected[expected.find(_table.id(to))] = _table.id(from)
	await _table.send(from, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(to)})
	for side: int in [HOST, 3, 5]:
		assert_eq(_seated(side), expected)
		assert_eq(_table.sides[side].room.storyteller_id, _table.id(to))


## Who sits where, as [param side] sees it.
func _seated(side: int) -> Array:
	var seats := _table.sides[side].room.game_setup.seats
	return seats.map(func(s: Seat) -> StringName: return s.player_id)


## Guests join until there are [param count] people. They have no computer.
func _fill_room(count: int) -> void:
	while _table.host_room().members.size() < count:
		var number := _table.host_room().members.size()
		var guest := Member.new(StringName("guest%d" % number), "Guest")
		guest.is_online = false
		_table.host_room().join(guest)


## The game's window on one side.
func _open_window(network: OnlineTable.NetworkScript) -> Main:
	var window: Main = MAIN.instantiate()
	window.network = network
	window.new_transport = _service.transport
	# Not those of whoever runs the tests
	var number := _settings.size()
	window.settings = Settings.new("user://test_ui_%d_%d.cfg" % [OS.get_process_id(), number])
	_settings.append(window.settings)
	return add_child_autofree(window)


func _type(edit: LineEdit, text: String) -> void:
	edit.text = text
	edit.text_changed.emit(text)


func _join_by_code(menu: MainMenu, display_name: String, code := FakeService.CODE) -> void:
	_type(menu.name_edit, display_name)
	_type(menu.code_edit, code)
	menu.join_button.pressed.emit()


## Clicks whoever is on [param side], then "Make Storyteller". Only without roles, or it asks first.
func _give(lobby: LobbyScreen, side: int) -> void:
	for list: MemberList in [lobby.players, lobby.spectators]:
		if list.row(_table.id(side)) != null:
			list.row(_table.id(side)).pressed.emit()
	lobby.give_button.pressed.emit()
	await _table.settle()


func _names(list: MemberList) -> Array:
	return list.rows().map(func(r: MemberRow) -> String: return r.name_label.text)


## The role names on this person's screen.
func _roles(lobby: LobbyScreen) -> Array:
	var texts := lobby.players.rows().map(func(r: MemberRow) -> String: return r.role_label.text)
	return texts.filter(func(t: String) -> bool: return t != "")
