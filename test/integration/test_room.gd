extends GutTest
## IT-ROOM: who is in a room, and where. Side 0 is the host.

const HOST := OnlineTable.HOST

var _table: OnlineTable


func before_each() -> void:
	_table = add_child_autofree(OnlineTable.new())


func after_each() -> void:
	await _table.close()


func _member(side: int) -> Member:
	return _table.host_room().member_by_id(_table.id(side))


func _names(list: Array) -> Array:
	return list.map(func(m: Member) -> String: return m.display_name)


func test_it_room_01_lob_02_creator_is_host_and_storyteller() -> void:
	await _table.open(1)
	for side in _table.sides:
		assert_eq(side.room.host_id, _table.id(HOST))
		assert_eq(side.room.storyteller_id, _table.id(HOST))
		assert_eq(side.room.game_setup.seats.size(), 1)
	assert_true(_table.sides[HOST].is_host())
	assert_false(_table.sides[1].is_host())


func test_it_room_02_net_09_full_seats_then_full_room() -> void:
	var room := Room.new()
	for i in 1 + RoomLimits.PLAYERS + RoomLimits.SPECTATORS:
		assert_eq(room.join(Member.new(StringName("m%d" % i), "P%d" % i)), RefuseReasons.NONE)

	assert_eq(room.game_setup.seats.size(), RoomLimits.PLAYERS)
	assert_eq(room.spectators()[0].display_name, "P16", "the 16th player watches")
	assert_eq(room.join(Member.new(&"late", "Late")), RefuseReasons.ROOM_FULL)
	assert_eq(room.members.size(), 26)


func test_it_room_03_net_12_names() -> void:
	await _table.open(1)
	await _table.join("  p1 ")
	await _table.join("P1")
	await _table.join("x".repeat(50))
	assert_eq(
		_names(_table.sides[1].room.members), ["P0", "P1", "p1 (2)", "P1 (3)", "x".repeat(20)]
	)

	var refused_side: int = await _table.join(" \n\t ")
	assert_eq(_table.refusals, [[refused_side, &"", RefuseReasons.NAME_EMPTY]])
	assert_eq(_table.id(refused_side), &"")
	assert_eq(_table.host_room().members.size(), 5)


func test_it_room_04_lob_02_host_hands_over_and_plays() -> void:
	await _table.open(5)
	await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(1)})
	var room := _table.sides[2].room
	assert_eq(room.storyteller_id, _table.id(1))
	assert_eq(_names(room.spectators()), [], "the host got their seat")
	assert_eq(room.host_id, _table.id(HOST), "still the host")
	assert_true(room.has_playing_host(), "everyone can show the warning")

	# The new Storyteller sets the game up, and the host no longer can
	assert_eq(await _table.send(1, RequestKinds.RANDOM_ROLES), RefuseReasons.NONE)
	assert_eq(await _table.send(HOST, RequestKinds.RANDOM_ROLES), RefuseReasons.NOT_ALLOWED)


func test_it_room_05_lob_02_only_the_host_hands_over() -> void:
	await _table.open(2)
	var to_self := {"member": _table.id(1)}
	assert_eq(
		await _table.send(1, RequestKinds.GIVE_STORYTELLER, to_self), RefuseReasons.NOT_ALLOWED
	)
	assert_eq(_table.host_room().storyteller_id, _table.id(HOST))


func test_it_room_06_lob_02_storyteller_leaves_the_lobby() -> void:
	await _table.open(6)
	await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(6)})
	await _table.send(6, RequestKinds.RANDOM_ROLES)
	assert_true(_table.host_room().can_start())

	_table.sides[6].leave_room()
	await _table.until(func() -> bool: return _table.host_room().members.size() == 6)
	await _table.settle()
	assert_eq(_table.sides[1].room.storyteller_id, &"")
	assert_false(_table.host_room().can_start())


func test_it_room_08_lob_04_player_leaves_during_setup() -> void:
	await _table.open(6)
	assert_eq(_table.host_room().game_setup.needed()[Teams.Kind.OUTSIDER], 1)

	_table.sides[3].leave_room()
	await _table.until(func() -> bool: return _table.host_room().members.size() == 6)
	await _table.settle()
	assert_eq(_table.host_room().game_setup.needed()[Teams.Kind.OUTSIDER], 0)
	assert_eq(_names(_table.sides[6].room.members), ["P0", "P1", "P2", "P4", "P5", "P6"])
	assert_eq(_table.sides[6].room.game_setup.seats.size(), 5)


func test_it_room_10_net_07_roles_stay_out_of_the_room() -> void:
	await _table.open(5)
	await _table.send(HOST, RequestKinds.RANDOM_ROLES)
	assert_eq(_table.host_room().game_setup.roles().size(), 5)
	assert_false(var_to_str(_table.host_room().to_view()).contains("ROLE_"))
	assert_eq(_table.sides[1].room.game_setup.roles().size(), 0)


func test_it_room_11_net_05_spots_are_fixed_during_a_game() -> void:
	await _table.open(5)
	await _table.send(HOST, RequestKinds.RANDOM_ROLES)
	await _table.send(HOST, RequestKinds.START_GAME)

	var late := await _table.join("Late")
	assert_eq(_names(_table.sides[late].room.spectators()), ["Late"])
	for request: Array in [[late, RequestKinds.TAKE_SEAT], [1, RequestKinds.LEAVE_SEAT]]:
		assert_eq(await _table.send(request[0], request[1]), RefuseReasons.NOT_NOW)
	var to_late := {"member": _table.id(late)}
	assert_eq(
		await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, to_late), RefuseReasons.NOT_NOW
	)


func test_it_room_12_net_07_clients_only_reach_the_host() -> void:
	await _table.open(3)
	for side: int in [1, 2, 3]:
		assert_eq(Array(_table.sides[side].multiplayer.get_peers()), [1])


func test_it_room_07_net_08_host_leaves_the_lobby() -> void:
	var service := FakeService.new()
	_table.new_transport = service.transport
	await _table.open(5)
	await _table.send(HOST, RequestKinds.RANDOM_ROLES)
	await _table.send(HOST, RequestKinds.MOVE_SEAT, {"member": _table.id(5), "position": 0})
	var code := _table.host_room().code

	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(1, [2, 3, 4, 5])
	for side: int in [1, 4]:
		var room := _table.sides[side].room
		assert_eq(_names(room.members), ["P1", "P2", "P3", "P4", "P5"])
		var seats := room.game_setup.seats.map(func(s: Seat) -> String: return s.display_name)
		assert_eq(seats, ["P5", "P1", "P2", "P3", "P4"])
		assert_eq(room.code, code)
		assert_eq(room.storyteller_id, &"", "the host was the Storyteller")
	assert_eq(_table.host_room().game_setup.roles(), [])


func test_it_room_09_net_08_new_host_starts_a_game() -> void:
	var service := FakeService.new()
	_table.new_transport = service.transport
	await _table.open(6)
	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(1, [2, 3, 4, 5, 6])

	await _table.send(1, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(1)})
	await _table.send(1, RequestKinds.RANDOM_ROLES)
	assert_eq(await _table.send(1, RequestKinds.START_GAME), RefuseReasons.NONE)
	await _table.confirm_all()
	for side in range(2, 7):
		assert_true(Roles.ALL.has(_table.view(side).role_id()))


func test_it_room_13_st_02_phase_lengths_set_in_the_lobby() -> void:
	await _table.open(5)
	var data := {"phase": Phases.TALKS, "seconds": 90}
	assert_eq(await _table.send(HOST, RequestKinds.SET_PHASE_SECONDS, data), RefuseReasons.NONE)
	var other := await _table.send(1, RequestKinds.SET_PHASE_SECONDS, data)
	assert_eq(other, RefuseReasons.NOT_ALLOWED)
	assert_eq(_table.sides[1].room.phase_seconds[Phases.TALKS], 90.0)

	# Every game in this room uses it, but not the next room
	for i in 2:
		await _table.send(HOST, RequestKinds.RANDOM_ROLES)
		await _table.send(HOST, RequestKinds.START_GAME)
		await _table.confirm_all()
		await _table.next_phase(Phases.TALKS)
		assert_almost_eq(GameManager.timer.time_left, 90.0, 1.0)
		await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.GOOD})
		await _table.send(HOST, RequestKinds.BACK_TO_LOBBY)
	assert_eq(GameManager.timer.durations, Phases.DEFAULT_SECONDS)
	assert_eq(Room.new().phase_seconds, Phases.DEFAULT_SECONDS)


func test_it_room_14_st_02_phase_lengths_survive_a_new_host() -> void:
	var service := FakeService.new()
	_table.new_transport = service.transport
	await _table.open(6)
	var data := {"phase": Phases.TALKS, "seconds": 90}
	await _table.send(HOST, RequestKinds.SET_PHASE_SECONDS, data)
	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(1, [2, 3, 4, 5, 6])

	await _table.send(1, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(1)})
	await _table.send(1, RequestKinds.RANDOM_ROLES)
	await _table.send(1, RequestKinds.START_GAME)
	await _table.confirm_all()
	await _table.next_phase(Phases.TALKS)
	assert_almost_eq(_table.view(2).time_left(), 90.0, 1.0)


func test_it_room_15_lob_06_random_roles_need_enough_players() -> void:
	await _table.open(RoomLimits.MIN_PLAYERS - 1)
	assert_eq(await _table.send(HOST, RequestKinds.RANDOM_ROLES), RefuseReasons.NOT_NOW)
	assert_eq(_table.host_room().game_setup.roles(), [])

	await _table.join("P5")
	assert_eq(await _table.send(HOST, RequestKinds.RANDOM_ROLES), RefuseReasons.NONE)
	assert_true(_table.host_room().can_start())


func test_it_room_16_net_08_host_reopens_their_own_room() -> void:
	await _table.open(5)
	await _table.send(HOST, RequestKinds.RANDOM_ROLES)
	var room := _table.host_room()
	room.take_over(room.member_by_id(room.host_id))
	assert_eq(room.game_setup.roles(), [])
