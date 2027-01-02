extends GutTest
## E2E-NET: real WebRTC connections, introduced by the real room service. Side 0 is the host and the
## Storyteller.

const HOST := OnlineTable.HOST
const ROLE_IDS := [Roles.IMP, Roles.POISONER, Roles.MONK, Roles.UNDERTAKER, Roles.SLAYER]
const MONK := 3
const SLAYER := 5

var _table: OnlineTable
var _service: LocalRoomService


func before_each() -> void:
	_table = add_child_autofree(OnlineTable.new())
	_service = LocalRoomService.new()
	_table.new_transport = _service.transport
	assert_true(_service.start(), "the room service needs Node")


func after_each() -> void:
	await _table.close()
	_service.stop()


## The WebRTC library warns when both sides close at the same moment, which is harmless. GUT would
## fail the test for it. Call it last.
func _ignore_closing_warnings() -> void:
	for error in get_errors():
		if error.contains_text("SCTP reset stream"):
			error.handled = true


func test_e2e_net_03_net_03_game_over_web_rtc() -> void:
	await _table.open(5)
	assert_eq(_table.host_room().code.length(), 6)
	await _table.start_game(ROLE_IDS)
	assert_eq(_table.view(MONK).role_id(), Roles.MONK)

	await _table.next_phase(Phases.DAWN)
	await _table.act(SLAYER, RequestKinds.CLAIM, {"target": _table.id(1)})
	for side in _table.sides.size():
		assert_eq(_table.view(side).winner(), Winners.GOOD)
	_ignore_closing_warnings()


func test_e2e_net_04_net_08_host_leaves_over_web_rtc() -> void:
	await _table.open(3)
	var code := _table.host_room().code
	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(1, [2, 3])
	assert_eq(_table.host_room().code, code)

	# The code still works, also for the old host
	var late: int = await _table.join("Late")
	assert_eq(_table.sides[late].room.members.size(), 4)
	assert_eq(_table.sides[late].room.host_id, _table.id(1))
	_ignore_closing_warnings()


func test_e2e_net_05_net_11_player_returns_over_web_rtc() -> void:
	await _table.open(5)
	await _table.start_game(ROLE_IDS)
	var id := _table.id(MONK)
	await _table.drop(MONK)
	await _table.bring_back(MONK)
	assert_eq(_table.id(MONK), id)
	assert_eq(_table.view(MONK).role_id(), Roles.MONK)
	_ignore_closing_warnings()


func test_e2e_net_06_net_14_service_stops_mid_game() -> void:
	if not _service.can_stop():
		pass_test("this one isn't ours to stop")
		return

	await _table.open(5)
	await _table.start_game(ROLE_IDS)
	_service.stop()

	# As when it's back, but has closed the room in the meantime
	for side in _table.sides:
		side._transport.service.refused.emit(RefuseReasons.ROOM_NOT_FOUND)
	assert_eq(await _table.send(HOST, RequestKinds.NEXT_PHASE), RefuseReasons.NONE)
	assert_eq(_table.view(MONK).phase(), _table.view(HOST).phase())
	assert_eq(_table.refusals, [], "nobody was thrown out")

	var transport: WebRtcTransport = _service.transport()
	transport.service.seconds_to_connect = 1.0
	_table._add_side().join_room(transport, _table.host_room().code, "Late")
	await _table.until(func() -> bool: return not _table.refusals.is_empty())
	assert_eq(_table.refusals.back()[2], RefuseReasons.CONNECTION_FAILED)

	# Without the host there's nothing to wait for
	_table.sides[HOST].leave_room()
	await _table.until(func() -> bool: return _table.refusals.size() == 6)
	for refusal: Array in _table.refusals.slice(1):
		assert_eq(refusal[2], RefuseReasons.ROOM_NOT_FOUND)
	_ignore_closing_warnings()


func test_e2e_net_07_net_01_refused_by_the_service() -> void:
	await _table.open(1)
	for code: String in ["", "nope", "ABC234", "../x"]:
		_table._add_side().join_room(_service.transport(), code, "Late")
	await _table.until(func() -> bool: return _table.refusals.size() == 4)
	for refusal: Array in _table.refusals:
		assert_eq(refusal[2], RefuseReasons.ROOM_NOT_FOUND)

	var older: WebRtcTransport = _service.transport()
	older.service.version = "0"
	_table._add_side().join_room(older, _table.host_room().code, "Older")
	await _table.until(func() -> bool: return _table.refusals.size() == 5)
	assert_eq(_table.refusals.back()[2], RefuseReasons.WRONG_VERSION)
	_ignore_closing_warnings()


func test_e2e_net_08_net_11_player_opens_a_second_copy() -> void:
	await _table.open(2)
	var id := _table.id(2)
	var copy := _open_copy(2)
	await _table.until(func() -> bool: return copy.my_id == id and not _table.refusals.is_empty())
	await _table.settle()
	assert_eq(_table.refusals, [[2, &"", RefuseReasons.CONNECTED_ELSEWHERE]])
	assert_eq(_table.id(2), &"", "the older copy is out")
	assert_eq(_table.host_room().members.size(), 3)
	_ignore_closing_warnings()


func test_e2e_net_09_net_08_host_opens_a_second_copy() -> void:
	await _table.open(2)
	var copy := _open_copy(HOST)
	await _table.until(func() -> bool: return copy.my_id != &"" and _table.id(HOST) == &"")
	await _table.until_hosted_by(1, [2])
	assert_eq(_table.refusals, [[HOST, &"", RefuseReasons.CONNECTED_ELSEWHERE]])
	assert_false(_table.sides[HOST].is_host(), "only one host is left")
	assert_eq(copy.room.host_id, _table.id(1))
	_ignore_closing_warnings()


## Starts the game once more on the computer of [param side], and presses Return there.
func _open_copy(side: int) -> OnlineTable.NetworkScript:
	var saved := _table.sides[side].saved
	var copy := _table._add_side()
	copy.saved.code = saved.code
	copy.saved.display_name = saved.display_name
	copy.saved.secret = saved.secret
	copy.saved.service_secret = saved.service_secret
	copy.saved.store()
	copy.return_to_room(_service.transport())
	return copy
