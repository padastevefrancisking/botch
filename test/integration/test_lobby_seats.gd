extends GutTest
## IT-SEATS: how many seats there are, and who sits in them (LOB-08). Side 0 is the host and the
## Storyteller at first.

const HOST := OnlineTable.HOST
const MAIN := preload("res://scenes/main.tscn")

var _table: OnlineTable
var _service: FakeService
var _path := "user://test_seats_%d.cfg" % OS.get_process_id()


func before_each() -> void:
	_service = FakeService.new()
	_table = add_child_autofree(OnlineTable.new())
	_table.new_transport = _service.transport


func after_each() -> void:
	await _table.close()
	DirAccess.remove_absolute(_path)


func test_it_seats_01_lob_08_joining_a_full_table() -> void:
	await _table.open(7)
	assert_eq(await _set_seats(7), RefuseReasons.NONE)
	var late := await _table.join("Late")
	var lobby := _open_window(late).lobby
	assert_eq(_watching(), [_table.id(late)])
	assert_true(lobby.seat_button.disabled)
	assert_eq(lobby.players_count.text, "7 of 7")
	assert_eq(await _table.send(late, RequestKinds.TAKE_SEAT), RefuseReasons.ROOM_FULL)

	# A seat is added
	await _set_seats(8)
	assert_false(lobby.seat_button.disabled)
	lobby.seat_button.pressed.emit()
	await _table.settle()
	assert_eq(_seated().back(), _table.id(late))

	# A seat is free again
	var last := await _table.join("Last")
	assert_eq(_watching(), [_table.id(last)])
	await _table.send(1, RequestKinds.LEAVE_SEAT)
	assert_eq(await _table.send(last, RequestKinds.TAKE_SEAT), RefuseReasons.NONE)


func test_it_seats_02_lob_08_impossible_numbers() -> void:
	await _table.open(9)
	assert_eq(await _set_seats(8), RefuseReasons.NOT_NOW, "someone would lose their seat")
	for wrong: Variant in [4, 16, 0, -1, 9.5, NAN, "10", null, true]:
		assert_eq(await _set_seats(wrong), RefuseReasons.BAD_REQUEST, str(wrong))
	assert_eq(_table.host_room().seat_count, RoomLimits.PLAYERS)
	assert_eq(_seated().size(), 9)

	assert_eq(await _set_seats(9), RefuseReasons.NONE)
	assert_eq(_seated().size(), 9)
	assert_eq(_table.sides[1].room.seat_count, 9, "everyone knows")


func test_it_seats_02_rule_03_fewest_seats_can_make_a_game() -> void:
	var sizes := Distribution.DISTRIBUTION_BY_PLAYER.keys()
	assert_eq([sizes.min(), sizes.max()], [RoomLimits.MIN_PLAYERS, RoomLimits.PLAYERS])


func test_it_seats_03_lob_08_two_people_want_the_last_seat() -> void:
	await _table.open(6)
	for side: int in [5, 6]:
		await _table.send(side, RequestKinds.LEAVE_SEAT)
	await _set_seats(5)
	_table.refusals.clear()
	for side: int in [6, 5]:
		_table.sides[side].request(RequestKinds.TAKE_SEAT)
	await _table.settle()
	assert_eq(_seated().size(), 5)
	assert_eq(_watching().size(), 1)
	assert_eq(_table.refusals.size(), 1)
	assert_eq(_table.refusals[0][2], RefuseReasons.ROOM_FULL)


func test_it_seats_04_lob_08_storyteller_moves_people() -> void:
	await _table.open(6)
	var lobby := _open_window(HOST).lobby
	lobby.deal_button.pressed.emit()
	await _table.settle()
	var moved := _table.id(2)
	lobby.players.row(moved).pressed.emit()
	assert_eq(lobby.move_button.text, LobbyScreen.TO_WATCHING)
	lobby.move_button.pressed.emit()
	await _table.settle()
	assert_eq(_watching(), [moved])
	assert_false(_table.view(HOST).setup_roles().has(moved), "their role is free again")
	assert_eq(_table.view(HOST).setup_roles().size(), 5, "the others keep theirs")

	# They are still chosen, so it's easy to take back
	assert_eq(lobby.move_button.text, LobbyScreen.TO_SEAT)
	await _set_seats(5)
	assert_true(lobby.move_button.disabled, "the table is full")
	var data := {"member": moved}
	assert_eq(await _table.send(HOST, RequestKinds.TAKE_SEAT, data), RefuseReasons.ROOM_FULL)
	await _set_seats(6)
	assert_false(lobby.move_button.disabled)
	lobby.move_button.pressed.emit()
	await _table.settle()
	assert_eq(_seated().back(), moved)
	assert_eq(_watching(), [])


func test_it_seats_04_net_09_no_space_to_watch() -> void:
	await _table.open(6)
	await _set_seats(6)
	var room := _table.host_room()
	for i in RoomLimits.SPECTATORS:
		room.join(Member.new(StringName("extra%d" % i), "Extra %d" % i))
	assert_eq(_watching().size(), RoomLimits.SPECTATORS)
	var data := {"member": _table.id(2)}
	assert_eq(await _table.send(HOST, RequestKinds.LEAVE_SEAT, data), RefuseReasons.ROOM_FULL)
	assert_eq(_seated().size(), 6)
	assert_eq(
		room.join(Member.new(&"one_more", "One more")), RefuseReasons.ROOM_FULL, "nobody else fits"
	)


func test_it_seats_05_lob_08_only_the_storyteller() -> void:
	await _table.open(6)
	await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(1)})
	await _table.send(5, RequestKinds.LEAVE_SEAT)
	# The host isn't the Storyteller any more
	for side: int in [HOST, 2]:
		assert_eq(await _set_seats(8, side), RefuseReasons.NOT_ALLOWED)
		var seated := {"member": _table.id(3)}
		var reason := await _table.send(side, RequestKinds.LEAVE_SEAT, seated)
		assert_eq(reason, RefuseReasons.NOT_ALLOWED)
		var watching := {"member": _table.id(5)}
		reason = await _table.send(side, RequestKinds.TAKE_SEAT, watching)
		assert_eq(reason, RefuseReasons.NOT_ALLOWED)
	assert_eq(_table.host_room().seat_count, RoomLimits.PLAYERS)
	assert_eq(_watching(), [_table.id(5)])

	for wrong: Variant in ["nobody", 7, null]:
		for kind: StringName in [RequestKinds.TAKE_SEAT, RequestKinds.LEAVE_SEAT]:
			var reason := await _table.send(1, kind, {"member": wrong})
			assert_eq(reason, RefuseReasons.BAD_REQUEST, "%s %s" % [kind, wrong])
	assert_eq(_table.host_room().storyteller_id, _table.id(1), "still telling the story")

	# Nor do the others see the buttons
	var host := _open_window(HOST).lobby
	host.players.row(_table.id(3)).pressed.emit()
	assert_true(host.chosen_panel.visible)
	for button: Button in [host.move_button, host.fewer_button, host.more_button]:
		assert_false(button.visible)


func test_it_seats_05_lob_08_not_during_a_game() -> void:
	await _table.open(6)
	await _table.send(6, RequestKinds.LEAVE_SEAT)
	await _table.start_game([Roles.CHEF, Roles.EMPATH, Roles.MONK, Roles.POISONER, Roles.IMP])
	assert_eq(await _set_seats(8), RefuseReasons.NOT_NOW)
	var data := {"member": _table.id(6)}
	assert_eq(await _table.send(HOST, RequestKinds.TAKE_SEAT, data), RefuseReasons.NOT_NOW)


func test_it_seats_06_net_08_new_host_keeps_the_number() -> void:
	await _table.open(6)
	await _set_seats(7)
	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(1, [2, 3, 4, 5, 6])
	assert_eq(_table.host_room().seat_count, 7)
	assert_eq(_table.sides[2].room.seat_count, 7)


func test_it_seats_07_lob_08_buttons_for_the_number() -> void:
	await _table.open(6)
	var lobby := _open_window(HOST).lobby
	assert_eq(lobby.players_count.text, "6 of 15")
	assert_true(lobby.more_button.disabled)
	lobby.fewer_button.pressed.emit()
	await _table.settle()
	assert_eq(lobby.players_count.text, "6 of 14")
	lobby.more_button.pressed.emit()
	await _table.settle()
	assert_eq(lobby.players_count.text, "6 of 15")

	# Never fewer than the players, nor than a game needs
	await _set_seats(6)
	assert_true(lobby.fewer_button.disabled)
	for side: int in [5, 6]:
		await _table.send(side, RequestKinds.LEAVE_SEAT)
	assert_false(lobby.fewer_button.disabled)
	await _set_seats(5)
	assert_true(lobby.fewer_button.disabled)
	assert_false(lobby.more_button.disabled)


## The smallest window shows 640x360, which is also the size of the web page.
func test_it_seats_08_lob_08_everything_fits() -> void:
	await _table.open(0)
	for i in RoomLimits.PLAYERS + 1:
		_table.host_room().join(Member.new(StringName("extra%d" % i), "Wwwwwwwwwwwwwwwwww%02d" % i))
	var lobby := _open_window(HOST).lobby
	lobby.is_in_browser = true
	for id: StringName in [&"extra0", &"extra15"]:
		lobby.show_message("Copied the code.")
		lobby.players.chosen.emit(id)
		await wait_process_frames(2)
		var needed := (lobby.get_node("Margin") as Control).get_combined_minimum_size()
		assert_lte(needed.x, 640.0, "width with %s chosen" % id)
		assert_lte(needed.y, 360.0, "height with %s chosen" % id)
		var labels: Array[Label] = [lobby.chosen_label, lobby.role_picker.player_label]
		var shown := labels.filter(func(l: Label) -> bool: return l.is_visible_in_tree())
		assert_eq(shown.size(), 1, "the name is there once")
		assert_eq(shown[0].text, _table.host_room().member_by_id(id).display_name)


func _set_seats(count: Variant, side := HOST) -> StringName:
	return await _table.send(side, RequestKinds.SET_SEAT_COUNT, {"count": count})


func _seated() -> Array:
	return _table.host_room().game_setup.seats.map(func(s: Seat) -> StringName: return s.player_id)


func _watching() -> Array:
	return _table.host_room().spectators().map(func(m: Member) -> StringName: return m.id)


func _open_window(side: int) -> Main:
	var window: Main = MAIN.instantiate()
	window.network = _table.sides[side]
	window.new_transport = _service.transport
	window.settings = Settings.new(_path)
	return add_child_autofree(window)
