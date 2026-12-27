extends GutTest
## IT-LOB: the Storyteller choosing roles on the lobby screen (LOB-04 to 06).
## Side 0 is the host and the Storyteller.

const HOST := OnlineTable.HOST
const MAIN := preload("res://scenes/main.tscn")

var _table: OnlineTable
var _service: FakeService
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


## The lobby on one side, in its own small screen.
func _open_lobby(side := HOST) -> LobbyScreen:
	var viewport: SubViewport = add_child_autofree(SubViewport.new())
	viewport.size = Vector2i(640, 360)
	var window: Main = MAIN.instantiate()
	window.network = _table.sides[side]
	window.new_transport = _service.transport
	window.settings = Settings.new(_path)
	viewport.add_child(window)
	return window.lobby


func _choose(lobby: LobbyScreen, side: int) -> void:
	lobby.players.row(_table.id(side)).pressed.emit()


func _give(lobby: LobbyScreen, role_id: StringName) -> void:
	lobby.role_picker.button(role_id).pressed.emit()
	await _table.settle()


func _roles(lobby: LobbyScreen) -> Array:
	return lobby.players.rows().map(func(r: MemberRow) -> String: return r.role_label.text)


func _counts(lobby: LobbyScreen) -> Array:
	return lobby.role_picker.counts.map(func(l: Label) -> String: return l.text)
