extends GutTest
## IT-LOB: the host removing people from the lobby (LOB-10). Side 0 is the host.

const HOST := OnlineTable.HOST
const MAIN := preload("res://scenes/main.tscn")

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


func _open_window(side: int) -> Main:
	var window: Main = MAIN.instantiate()
	window.network = _table.sides[side]
	window.new_transport = _service.transport
	window.settings = Settings.new(_path)
	return add_child_autofree(window)
