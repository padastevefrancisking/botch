extends GutTest
## IT-CONN: losing the connection in the lobby, or while a game ends. Spots are held for a while.
## Side 0 is the host, and the Storyteller unless a test says otherwise.

const HOST := OnlineTable.HOST
const FIVE := [Roles.IMP, Roles.POISONER, Roles.MONK, Roles.UNDERTAKER, Roles.SLAYER]
const OK := RefuseReasons.NONE
const NOT_NOW := RefuseReasons.NOT_NOW

var _table: OnlineTable
var _service: FakeService


func before_each() -> void:
	_service = FakeService.new()
	_table = add_child_autofree(OnlineTable.new())
	_table.new_transport = _service.transport


func after_each() -> void:
	await _table.close()


func test_it_conn_31_net_11_short_drop_in_the_lobby() -> void:
	await _table.open(6)
	await _table.send(6, RequestKinds.LEAVE_SEAT)
	await _table.send(HOST, RequestKinds.RANDOM_ROLES)
	var before := _spots()
	await _table.drop(2)
	assert_eq(_spots(), before)
	assert_eq(await _table.send(HOST, RequestKinds.START_GAME), NOT_NOW, "someone is away")
	await _table.bring_back(2)
	assert_eq(_spots(), before)

	# As when the host's internet fails for a moment
	for side: int in [1, 2, 3, 4, 5, 6]:
		await _table.drop(side)
	for side: int in [6, 5, 4, 3, 2, 1]:
		await _table.bring_back(side)
	assert_eq(_spots(), before)
	assert_eq(await _table.send(HOST, RequestKinds.START_GAME), OK)


func test_it_conn_36_net_11_away_for_too_long() -> void:
	await _table.open(5)
	await _table.send(HOST, RequestKinds.RANDOM_ROLES)
	assert_eq(_table.sides[HOST].seconds_to_return, 60.0)
	_table.sides[HOST].seconds_to_return = 0.3
	await _table.drop(2)
	await _table.until(func() -> bool: return _table.host_room().members.size() == 5)
	assert_eq(_table.host_room().game_setup.seats.size(), 4, "the seat is free")


func test_it_conn_37_net_11_each_drop_has_its_own_minute() -> void:
	await _table.open(5)
	var id := _table.id(2)
	_table.sides[HOST].seconds_to_return = 1.0
	await _table.drop(2)
	await _table.bring_back(2)
	_table.sides[HOST].seconds_to_return = 60.0
	await _table.drop(2)
	await wait_seconds(1.2)
	assert_not_null(_table.host_room().member_by_id(id), "only the first minute is over")


func test_it_conn_38_lob_02_storyteller_drops_in_the_lobby() -> void:
	await _table.open(6)
	await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(2)})
	await _table.send(2, RequestKinds.RANDOM_ROLES)
	var room := _table.host_room()
	var teller := room.member_by_id(_table.id(2))
	var look := teller.look
	await _table.drop(2)
	assert_eq(room.storyteller_id, &"")
	assert_eq(room.game_setup.roles(), [])
	assert_eq(room.game_setup.seats.back().player_id, teller.id, "held as a player")

	# Without a free seat, they watch
	await _table.bring_back(2)
	await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, {"member": teller.id})
	await _table.send(2, RequestKinds.SET_SEAT_COUNT, {"count": 6})
	await _table.drop(2)
	assert_eq(room.spectators().map(func(m: Member) -> StringName: return m.id), [teller.id])
	await _table.bring_back(2)
	assert_eq(room.member_by_id(teller.id).look, look)


func test_it_conn_39_lob_03_a_spectator_who_is_away_blocks_nobody() -> void:
	await _table.open(6)
	await _table.send(6, RequestKinds.LEAVE_SEAT)
	await _table.send(HOST, RequestKinds.RANDOM_ROLES)
	await _table.drop(6)
	assert_eq(await _table.send(HOST, RequestKinds.START_GAME), OK)
	await _table.confirm_all()
	await _table.bring_back(6)
	assert_eq(_table.view(6).phase(), Phases.FIRST_NIGHT, "they can watch it")


func test_it_conn_42_net_11_the_minute_ends_during_a_game() -> void:
	await _table.open(6)
	await _table.send(6, RequestKinds.LEAVE_SEAT)
	await _table.send(HOST, RequestKinds.RANDOM_ROLES)
	_table.sides[HOST].seconds_to_return = 1.0
	await _table.drop(6)
	await _table.send(HOST, RequestKinds.START_GAME)
	assert_eq(_table.host_room().members.size(), 7, "still held")
	await _table.confirm_all()
	await _table.until(func() -> bool: return _table.host_room().members.size() == 6)
	assert_true(_table.host_room().is_playing)
	assert_eq(_table.host_room().game_setup.seats.size(), 5)


func test_it_conn_40_net_11_away_while_the_game_ends() -> void:
	await _table.open(6)
	await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(6)})
	await _table.send(HOST, RequestKinds.LEAVE_SEAT)
	await _table.start_game(FIVE)
	var before := _spots()
	await _table.drop(3)
	await _table.send(6, RequestKinds.DECLARE_WINNER, {"winner": Winners.GOOD})
	assert_eq(await _table.send(HOST, RequestKinds.BACK_TO_LOBBY), OK)
	await _table.bring_back(3)
	assert_eq(_spots()["seats"], before["seats"])
	assert_eq(_spots()["looks"], before["looks"])

	# Not forever
	await _table.start_game(FIVE)
	await _table.drop(3)
	await _table.send(6, RequestKinds.DECLARE_WINNER, {"winner": Winners.GOOD})
	_table.sides[HOST].seconds_to_return = 0.3
	await _table.send(HOST, RequestKinds.BACK_TO_LOBBY)
	assert_eq(_table.host_room().game_setup.seats.size(), 5)
	await _table.until(func() -> bool: return _table.host_room().game_setup.seats.size() == 4)


func test_it_conn_41_lob_02_giving_it_to_someone_away() -> void:
	pending("the host has to refuse it in Requests._give_storyteller, which the owner writes")
	return
	@warning_ignore("unreachable_code")
	await _table.open(5)
	var away := _table.id(2)
	await _table.drop(2)
	assert_eq(await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, {"member": away}), NOT_NOW)
	assert_eq(_table.host_room().storyteller_id, _table.id(HOST))


func test_it_conn_43_net_08_someone_drops_while_the_storyteller_finds_the_new_host() -> void:
	await _table.open(5)
	await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(2)})
	var room := _table.host_room()
	room.take_over(room.member_by_id(_table.id(1)))
	var other := room.member_by_id(_table.id(3))
	room.bring_back(other, other.peer_id)
	room.drop(other)
	assert_eq(room.storyteller_id, _table.id(2), "everyone keeps their spot")


func test_it_conn_44_lob_02_returning_storyteller_no_longer_sees_the_roles() -> void:
	await _table.open(6)
	await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(2)})
	await _table.send(2, RequestKinds.RANDOM_ROLES)
	assert_eq(_table.view(2).setup_roles().size(), 6)

	# Their game stays open and keeps trying to return
	var member := _table.host_room().member_by_id(_table.id(2))
	_table.sides[2]._close_peer()
	_table.sides[2]._on_host_lost()
	await _table.until(func() -> bool: return not member.is_online)
	_table.sides[2]._transport.open_as_client()
	await _table.until(func() -> bool: return _table.id(2) != &"")
	await _table.settle()
	assert_eq(_table.view(2).setup_roles(), {})


## Who sits where, with which role and character, as the host has it.
func _spots() -> Dictionary:
	var room := _table.host_room()
	var looks := {}
	for m in room.members:
		looks[m.id] = m.look
	return {
		"storyteller": room.storyteller_id,
		"seats": room.game_setup.seats.map(func(s: Seat) -> StringName: return s.player_id),
		"roles": room.game_setup.seats.map(func(s: Seat) -> RoleDef: return s.role),
		"looks": looks,
	}
