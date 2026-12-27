extends GutTest
## IT-LOB: the Storyteller choosing roles and the seat order on the lobby screen (LOB-04 to 06).
## Side 0 is the host and the Storyteller. The dragging uses real mouse events.

const HOST := OnlineTable.HOST
const MAIN := preload("res://scenes/main.tscn")

var _table: OnlineTable
var _service: FakeService
var _viewport: SubViewport
var _path := "user://test_setup_%d.cfg" % OS.get_process_id()


func before_each() -> void:
	_service = FakeService.new()
	_table = add_child_autofree(OnlineTable.new())
	_table.new_transport = _service.transport


func after_each() -> void:
	await _table.close()
	DirAccess.remove_absolute(_path)


func test_it_lob_14_lob_05_taking_someones_role() -> void:
	await _table.open(5)
	var lobby := _open_lobby()
	_choose(lobby, 1)
	assert_true(lobby.role_picker.visible)
	await _give(lobby, Roles.CHEF)
	_choose(lobby, 2)
	await _give(lobby, Roles.IMP)
	assert_eq(lobby.role_picker.button(Roles.CHEF).text, "Chef (P1)")
	assert_true(lobby.role_picker.button(Roles.IMP).button_pressed)

	await _give(lobby, Roles.CHEF)
	assert_eq(_roles(lobby), ["Imp", "Chef", "", "", ""])
	assert_eq(lobby.role_picker.button(Roles.IMP).text, "Imp (P1)")
	assert_eq(lobby.status.text, "3 players have no role yet.")

	lobby.role_picker.none_button.pressed.emit()
	await _table.settle()
	assert_eq(_roles(lobby), ["Imp", "", "", "", ""])
	assert_true(lobby.role_picker.none_button.disabled)


func test_it_lob_15_rule_07_baron_changes_the_counts() -> void:
	await _table.open(7)
	var lobby := _open_lobby()
	_choose(lobby, 1)
	var before := _counts(lobby)
	assert_eq(
		before, ["Townsfolk  0 of 5", "Outsiders  0 of 0", "Minions  0 of 1", "Demon  0 of 1"]
	)
	await _give(lobby, Roles.BARON)
	assert_eq(
		_counts(lobby),
		["Townsfolk  0 of 3", "Outsiders  0 of 2", "Minions  1 of 1", "Demon  0 of 1"]
	)
	lobby.role_picker.none_button.pressed.emit()
	await _table.settle()
	assert_eq(_counts(lobby), before)


func test_it_lob_15_lob_03_counts_with_too_few_players() -> void:
	await _table.open(4)
	var lobby := _open_lobby()
	_choose(lobby, 1)
	await _give(lobby, Roles.IMP)
	assert_eq(_counts(lobby), ["Townsfolk  0", "Outsiders  0", "Minions  0", "Demon  1"])


func test_it_lob_16_lob_04_buttons_move_one_seat() -> void:
	await _table.open(5)
	var lobby := _open_lobby()
	_choose(lobby, 1)
	await _give(lobby, Roles.CHEF)
	var first := lobby.players.row(_table.id(1))
	assert_true(first.up_button.disabled)
	assert_false(first.down_button.disabled)
	assert_true(lobby.players.row(_table.id(5)).down_button.disabled)

	first.down_button.pressed.emit()
	await _table.settle()
	assert_eq(_names(lobby), ["P2", "P1", "P3", "P4", "P5"])
	assert_eq(_roles(lobby), ["", "Chef", "", "", ""])
	first.up_button.pressed.emit()
	await _table.settle()
	assert_eq(_names(lobby), ["P1", "P2", "P3", "P4", "P5"])


func test_it_lob_17_lob_04_chosen_player_leaves() -> void:
	await _table.open(6)
	var lobby := _open_lobby()
	_choose(lobby, 3)
	assert_false(lobby.people[0].visible)
	_table.sides[3].leave_room()
	await _table.until(func() -> bool: return _table.host_room().members.size() == 6)
	assert_false(lobby.role_picker.visible)
	assert_true(lobby.people[0].visible, "the others are back")

	_choose(lobby, 4)
	await _table.send(4, RequestKinds.LEAVE_SEAT)
	assert_false(lobby.role_picker.visible, "spectators have no role")
	_choose(lobby, 5)
	lobby.role_picker.done_button.pressed.emit()
	assert_false(lobby.role_picker.visible)
	assert_false(lobby.chosen_panel.visible)


func test_it_lob_27_lob_04_players_cannot_change_the_order() -> void:
	await _table.open(5)
	var lobby := _open_lobby(1)
	watch_signals(lobby.players)
	assert_false(lobby.players.row(_table.id(2)).up_button.visible)
	assert_false(lobby.shuffle_button.visible)
	await _start_drag(lobby, 1)
	assert_false(_viewport.gui_is_dragging(), "it does not even begin")
	await _move_mouse(_at(lobby, 4, 0.9))
	await _release(_at(lobby, 4, 0.9))
	assert_signal_not_emitted(lobby.players, "move_wanted")
	var data := {"member": _table.id(1), "position": 3}
	assert_eq(await _table.send(1, RequestKinds.MOVE_SEAT, data), RefuseReasons.NOT_ALLOWED)

	# Nor a host who plays, although they can choose people
	await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(5)})
	var host := _open_lobby()
	_choose(host, 2)
	assert_true(host.chosen_panel.visible)
	assert_false(host.role_picker.visible)
	assert_false(host.players.row(_table.id(2)).up_button.visible)


func test_it_lob_31_lob_04_dragging() -> void:
	await _table.open(5)
	var lobby := _open_lobby()
	_choose(lobby, 1)
	await _give(lobby, Roles.CHEF)
	# Who is dragged, over whom, how far down that row, and the order after
	for step: Array in [
		[1, 5, 0.9, ["P2", "P3", "P4", "P5", "P1"]],
		[1, 2, 0.1, ["P1", "P2", "P3", "P4", "P5"]],
		[1, 2, 0.9, ["P2", "P1", "P3", "P4", "P5"]],
		[5, 3, 0.1, ["P2", "P1", "P5", "P3", "P4"]],
		[5, 4, 0.1, ["P2", "P1", "P3", "P5", "P4"]],
	]:
		await _drag(lobby, step[0], step[1], step[2])
		assert_eq(_names(lobby), step[3])
	assert_eq(_roles(lobby), ["", "Chef", "", "", ""])
	assert_eq(_seat_order(), ["P2", "P1", "P3", "P5", "P4"], "for the host too")


func test_it_lob_32_lob_04_drops_that_change_nothing() -> void:
	await _table.open(5)
	var lobby := _open_lobby()
	watch_signals(lobby.players)
	for drop: Array in [[2, 0.1], [2, 0.9], [1, 0.9], [3, 0.1]]:
		await _drag(lobby, 2, drop[0], drop[1])
	await _start_drag(lobby, 2)
	assert_true(_viewport.gui_is_dragging())
	await _move_mouse(_at(lobby, 4, 0.9))
	assert_true(lobby.players._line.visible)
	await _move_mouse(lobby.status.get_global_rect().get_center())
	assert_false(lobby.players._line.visible)
	await _release(lobby.status.get_global_rect().get_center())
	assert_signal_not_emitted(lobby.players, "move_wanted")
	assert_eq(_names(lobby), ["P1", "P2", "P3", "P4", "P5"])


func test_it_lob_33_lob_04_people_come_and_go_during_a_drag() -> void:
	await _table.open(6)
	var lobby := _open_lobby()
	# P1 leaves and P7 joins, so every position shifts
	await _start_drag(lobby, 2)
	_table.sides[1].leave_room()
	await _table.until(func() -> bool: return _table.host_room().members.size() == 6)
	await _table.join("P7")
	await _wait_frames()
	await _move_mouse(_at(lobby, 5, 0.9))
	await _release(_at(lobby, 5, 0.9))
	assert_eq(_names(lobby), ["P3", "P4", "P5", "P2", "P6", "P7"])

	# The one who is dragged leaves
	watch_signals(lobby.players)
	await _start_drag(lobby, 3)
	_table.sides[3].leave_room()
	await _table.until(func() -> bool: return _table.host_room().members.size() == 6)
	await _wait_frames()
	await _move_mouse(_at(lobby, 6, 0.9))
	await _release(_at(lobby, 6, 0.9))
	assert_signal_not_emitted(lobby.players, "move_wanted")
	assert_eq(_names(lobby), ["P4", "P5", "P2", "P6", "P7"])


func test_it_lob_38_lob_06_shuffling() -> void:
	await _table.open(6)
	var lobby := _open_lobby()
	assert_true(lobby.shuffle_button.disabled, "nothing to shuffle")
	lobby.deal_button.pressed.emit()
	var before := _roles(lobby)
	var orders := {}
	for i in 12:
		lobby.shuffle_button.pressed.emit()
		var now := _roles(lobby)
		orders[now] = true
		now = now.duplicate()
		now.sort()
		var expected := before.duplicate()
		expected.sort()
		assert_eq(now, expected)
	assert_gt(orders.size(), 1)
	assert_false(lobby.start_button.disabled)


## The lobby on one side, alone in its own small screen so the mouse only reaches this one.
func _open_lobby(side := HOST) -> LobbyScreen:
	_viewport = add_child_autofree(SubViewport.new())
	_viewport.size = Vector2i(640, 360)
	var window: Main = MAIN.instantiate()
	window.network = _table.sides[side]
	window.new_transport = _service.transport
	window.settings = Settings.new(_path)
	_viewport.add_child(window)
	return window.lobby


func _choose(lobby: LobbyScreen, side: int) -> void:
	lobby.players.row(_table.id(side)).pressed.emit()


func _give(lobby: LobbyScreen, role_id: StringName) -> void:
	lobby.role_picker.button(role_id).pressed.emit()
	await _table.settle()


func _names(lobby: LobbyScreen) -> Array:
	return lobby.players.rows().map(func(r: MemberRow) -> String: return r.name_label.text)


func _roles(lobby: LobbyScreen) -> Array:
	return lobby.players.rows().map(func(r: MemberRow) -> String: return r.role_label.text)


func _counts(lobby: LobbyScreen) -> Array:
	return lobby.role_picker.counts.map(func(l: Label) -> String: return l.text)


func _seat_order() -> Array:
	return _table.host_room().game_setup.seats.map(func(s: Seat) -> String: return s.display_name)


## Drags the player on side [param from] onto the row of [param over], [param part] of the way down.
func _drag(lobby: LobbyScreen, from: int, over: int, part: float) -> void:
	await _start_drag(lobby, from)
	await _move_mouse(_at(lobby, over, part))
	await _release(_at(lobby, over, part))
	await _table.settle()


func _start_drag(lobby: LobbyScreen, side: int) -> void:
	await _wait_frames()
	var start := _at(lobby, side, 0.5)
	_press(start, true)
	await _move_mouse(start + Vector2(20, 0))


func _release(at: Vector2) -> void:
	_press(at, false)
	await _wait_frames()


func _press(at: Vector2, is_down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if is_down else 0
	event.pressed = is_down
	event.position = at
	event.global_position = at
	_viewport.push_input(event)


func _move_mouse(to: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	event.position = to
	event.global_position = to
	event.relative = Vector2(20, 0)
	_viewport.push_input(event)
	await _wait_frames()


func _at(lobby: LobbyScreen, side: int, part: float) -> Vector2:
	var rect := lobby.players.row(_table.id(side)).get_global_rect()
	return rect.position + Vector2(60, rect.size.y * part)


## Containers place their children a frame later.
func _wait_frames() -> void:
	for i in 2:
		await get_tree().process_frame
