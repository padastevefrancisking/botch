extends GutTest
## IT-LOB: what the host and the Storyteller decide in the lobby besides the roles: how long each
## phase lasts (ST-02) and who is removed (LOB-10). Side 0 is both at first.

const HOST := OnlineTable.HOST
const MAIN := preload("res://scenes/main.tscn")
const USUAL := Phases.DEFAULT_SECONDS

var _table: OnlineTable
var _service: FakeService
var _path := "user://test_control_%d.cfg" % OS.get_process_id()


func before_each() -> void:
	_service = FakeService.new()
	_table = add_child_autofree(OnlineTable.new())
	_table.new_transport = _service.transport


func after_each() -> void:
	await _table.close()
	DirAccess.remove_absolute(_path)


func test_it_lob_23_lob_10_removing_a_player_with_a_role() -> void:
	await _table.open(5)
	var host := _open_window(HOST).lobby
	var removed := _open_window(2)
	host.deal_button.pressed.emit()
	await _table.settle()
	assert_false(host.start_button.disabled)

	# It asks first
	var id := _table.id(2)
	host.players.row(id).pressed.emit()
	host.remove_button.pressed.emit()
	assert_true(host.confirm.visible)
	host.confirm.no_button.pressed.emit()
	assert_not_null(_table.host_room().member_by_id(id), "changed their mind")
	host.remove_button.pressed.emit()
	host.confirm.yes_button.pressed.emit()
	await _table.until(func() -> bool: return removed.menu.visible)

	assert_eq(removed.menu.message.text, Messages.REFUSED[RefuseReasons.REMOVED])
	assert_null(_table.host_room().member_by_id(id))
	assert_null(_table.sides[1].room.member_by_id(id), "everyone knows")
	assert_true(host.start_button.disabled)
	assert_false(host.chosen_panel.visible)

	# There is no ban
	await _table.bring_back(2)
	assert_true(removed.lobby.visible)
	assert_eq(_table.host_room().members.size(), 6)
	assert_eq(_table.view(HOST).setup_roles().get(id, &""), &"", "without a role")


func test_it_lob_23_lob_10_removing_the_storyteller_or_someone_away() -> void:
	await _table.open(3)
	await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(1)})
	await _table.send(1, RequestKinds.RANDOM_ROLES)
	var host := _open_window(HOST).lobby
	host.storyteller.row(_table.id(1)).pressed.emit()
	host.remove_button.pressed.emit()
	host.confirm.yes_button.pressed.emit()
	await _table.settle()
	assert_eq(_table.host_room().storyteller_id, &"")
	assert_eq(_table.host_room().game_setup.roles(), [])

	# Nobody is there to be told
	var away := _table.host_room().member_by_id(_table.id(3))
	away.is_online = false
	var before := _table.refusals.size()
	var data := {"member": away.id}
	assert_eq(await _table.send(HOST, RequestKinds.REMOVE_MEMBER, data), RefuseReasons.NONE)
	assert_eq(_table.host_room().members.size(), 2)
	assert_eq(_table.refusals.size(), before)


func test_it_lob_24_lob_10_who_can_remove_someone() -> void:
	await _table.open(5)
	await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(1)})
	var target := {"member": _table.id(2)}
	for side: int in [1, 3]:
		var reason := await _table.send(side, RequestKinds.REMOVE_MEMBER, target)
		assert_eq(reason, RefuseReasons.NOT_ALLOWED, "not the Storyteller, nor a player")
	for wrong: Variant in [_table.id(HOST), "nobody", 7, null]:
		var reason := await _table.send(HOST, RequestKinds.REMOVE_MEMBER, {"member": wrong})
		assert_eq(reason, RefuseReasons.BAD_REQUEST, str(wrong))
	assert_eq(_table.host_room().members.size(), 6)

	# The Storyteller sees no button for it, and the host has none for themselves
	var teller := _open_window(1).lobby
	teller.players.row(_table.id(2)).pressed.emit()
	assert_true(teller.chosen_panel.visible)
	assert_false(teller.remove_button.visible)
	var host := _open_window(HOST).lobby
	host.players.row(_table.id(HOST)).pressed.emit()
	assert_false(host.remove_button.visible)
	host.players.row(_table.id(2)).pressed.emit()
	assert_true(host.remove_button.visible)


func test_it_lob_24_lob_10_not_during_a_game() -> void:
	await _table.open(5)
	await _table.start_game([Roles.CHEF, Roles.EMPATH, Roles.MONK, Roles.POISONER, Roles.IMP])
	var data := {"member": _table.id(2)}
	assert_eq(await _table.send(HOST, RequestKinds.REMOVE_MEMBER, data), RefuseReasons.NOT_NOW)
	assert_eq(_table.host_room().members.size(), 6)


func test_it_lob_25_st_02_phase_lengths() -> void:
	await _table.open(1)
	var host := _open_window(HOST).lobby
	var other := _open_window(1).lobby
	for lobby: LobbyScreen in [host, other]:
		lobby.phases_button.pressed.emit()
		assert_true(lobby.phase_lengths.visible)
		for phase in USUAL:
			assert_eq(PhaseRow.read(lobby.phase_lengths.row(phase).edit.text), USUAL[phase])
	var talks := host.phase_lengths.row(Phases.TALKS)
	assert_eq(talks.edit.text, "5:00")

	# What is typed, and what comes of it
	for step: Array in [
		["2:30", 150.0, "2:30"],
		["7", 420.0, "7:00"],
		["0:01", 5.0, "0:05"],
		["99:00", 3600.0, "60:00"],
		["1:90", 150.0, "2:30"],
		["0.5", 30.0, "0:30"],
		["soon", 30.0, "0:30"],
		["-3", 30.0, "0:30"],
		["", 30.0, "0:30"],
	]:
		await _type(talks, step[0])
		assert_eq(_table.host_room().phase_seconds[Phases.TALKS], step[1], step[0])
		assert_eq(talks.edit.text, step[2], step[0])
		assert_eq(other.phase_lengths.row(Phases.TALKS).edit.text, step[2], "everyone sees it")

	host.phase_lengths.usual_button.pressed.emit()
	await _table.settle()
	assert_eq(_table.host_room().phase_seconds, USUAL)
	assert_eq(talks.edit.text, "5:00")
	host.phase_lengths.back_button.pressed.emit()
	assert_false(host.phase_lengths.visible)


func test_it_lob_25_st_02_buttons_for_phase_lengths() -> void:
	await _table.open(0)
	var lengths := _open_window(HOST).lobby.phase_lengths
	lengths.show()
	# Seconds before, and after more and after less
	for step: Array in [
		[5, 10, 5], [55, 60, 50], [60, 90, 55], [75.5, 90, 60], [600, 660, 570], [3600, 3600, 3540]
	]:
		for is_more: bool in [true, false]:
			var data := {"phase": Phases.VOTING, "seconds": step[0]}
			await _table.send(HOST, RequestKinds.SET_PHASE_SECONDS, data)
			var row := lengths.row(Phases.VOTING)
			var button := row.more_button if is_more else row.less_button
			button.pressed.emit()
			await _table.settle()
			var expected := float(step[1] if is_more else step[2])
			assert_eq(_table.host_room().phase_seconds[Phases.VOTING], expected, str(step))


func test_it_lob_25_st_02_only_the_storyteller_changes_them() -> void:
	await _table.open(2)
	var other := _open_window(1).lobby
	other.phases_button.pressed.emit()
	var row := other.phase_lengths.row(Phases.TALKS)
	assert_false(row.edit.editable)
	assert_false(row.more_button.visible)
	assert_false(other.phase_lengths.usual_button.visible)

	# It follows whoever is the Storyteller now
	await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(1)})
	assert_true(row.edit.editable)
	assert_true(row.more_button.visible)
	assert_true(other.phase_lengths.usual_button.visible)


func test_it_lob_44_st_02_typing_while_something_changes() -> void:
	await _table.open(1)
	var lobby := _open_window(HOST).lobby
	lobby.phases_button.pressed.emit()
	var edit := lobby.phase_lengths.row(Phases.TALKS).edit
	edit.grab_focus()
	edit.text = "4:"
	await _table.join("P2")
	assert_eq(edit.text, "4:", "still theirs")
	edit.text = "4:30"
	edit.release_focus()
	await _table.settle()
	assert_eq(_table.host_room().phase_seconds[Phases.TALKS], 270.0)


func test_it_lob_43_lob_06_dealing_over_picked_roles() -> void:
	await _table.open(5)
	var lobby := _open_window(HOST).lobby
	lobby.deal_button.pressed.emit()
	assert_false(lobby.confirm.visible, "nothing to lose")
	await _table.settle()
	lobby.deal_button.pressed.emit()
	assert_false(lobby.confirm.visible, "those were random too")
	await _table.settle()

	lobby.players.row(_table.id(1)).pressed.emit()
	lobby.role_picker.button(Roles.CHEF).pressed.emit()
	await _table.settle()
	var picked := _table.view(HOST).setup_roles()
	lobby.deal_button.pressed.emit()
	assert_true(lobby.confirm.visible)
	lobby.confirm.no_button.pressed.emit()
	await _table.settle()
	assert_eq(_table.view(HOST).setup_roles(), picked, "changed their mind")

	lobby.deal_button.pressed.emit()
	lobby.confirm.yes_button.pressed.emit()
	await _table.settle()
	assert_true(_table.host_room().game_setup.can_start())
	lobby.deal_button.pressed.emit()
	assert_false(lobby.confirm.visible, "random again")


func _open_window(side: int) -> Main:
	var window: Main = MAIN.instantiate()
	window.network = _table.sides[side]
	window.new_transport = _service.transport
	window.settings = Settings.new(_path)
	return add_child_autofree(window)


func _type(row: PhaseRow, text: String) -> void:
	row.edit.grab_focus()
	row.edit.text = text
	row.edit.text_submitted.emit(text)
	await _table.settle()
