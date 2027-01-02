extends GutTest
## IT-LINK: Network works with any [Transport], and copes when one fails. Side 0 is the host.

const HOST := OnlineTable.HOST


## Can't open or find anything.
class BrokenTransport:
	extends Transport

	func host() -> void:
		failed.emit(RefuseReasons.CONNECTION_FAILED)

	func join(_code: String) -> void:
		failed.emit(RefuseReasons.CONNECTION_FAILED)


## Lets everyone in at once, but never introduces them to the host.
class LonelyService:
	extends RoomService

	var round_number := 1

	func start(_identity_hash: String, p_code := "") -> void:
		self.code = p_code if p_code != "" else "ABC234"
		welcomed.emit(p_code == "", round_number, 2, [])

	func reconnect() -> void:
		welcomed.emit(false, round_number, 2, [])

	func poll(_delta: float) -> void:
		pass


var _table: OnlineTable


func before_each() -> void:
	_table = add_child_autofree(OnlineTable.new())


func after_each() -> void:
	await _table.close()


func test_it_link_01_net_03_another_method_plays_the_same() -> void:
	_table.new_transport = func() -> Transport: return WebSocketTransport.new()
	await _table.open(5)
	assert_true(_table.host_room().code.begins_with("WS"))
	await _table.start_game([Roles.IMP, Roles.POISONER, Roles.MONK, Roles.UNDERTAKER, Roles.SLAYER])
	await _table.next_phase(Phases.DAWN)
	await _table.act(5, RequestKinds.CLAIM, {"target": _table.id(1)})
	for side in _table.sides.size():
		assert_eq(_table.view(side).winner(), Winners.GOOD)


func test_it_link_02_net_01_code_reaches_everyone() -> void:
	await _table.open(2)
	assert_ne(_table.host_room().code, "")
	for side in _table.sides:
		assert_eq(side.room.code, _table.host_room().code)


func test_it_link_03_net_01_bad_codes() -> void:
	await _table.open(1)
	var network := _table.sides[1]
	for code: String in ["", "nonsense", "-5", "99999999"]:
		network.join_room(LocalTransport.new(), code, "P1")
		assert_eq(_table.refusals.back(), [1, &"", RefuseReasons.ROOM_NOT_FOUND])
	assert_eq(network.my_id, &"")
	assert_eq(network.get_child_count(), 0, "nothing is left behind")

	# And they can still join properly afterwards
	network.join_room(LocalTransport.new(), _table.host_room().code, "P1")
	await _table.until(func() -> bool: return network.my_id != &"")
	assert_eq(network.room.code, _table.host_room().code)


func test_it_link_04_net_03_broken_method() -> void:
	await _table.open(1)
	for side: int in [HOST, 1]:
		var network := _table.sides[side]
		if side == HOST:
			network.host_room(BrokenTransport.new(), "P0")
		else:
			network.join_room(BrokenTransport.new(), "ABC", "P1")
		assert_eq(_table.refusals.back(), [side, &"", RefuseReasons.CONNECTION_FAILED])
		assert_false(network.is_host())
		assert_eq(network.room.members.size(), 0)


func test_it_link_05_net_12_hosting_without_a_name() -> void:
	await _table.open(1)
	_table.sides[1].host_room(LocalTransport.new(), "  ")
	assert_eq(_table.refusals.back(), [1, &"", RefuseReasons.NAME_EMPTY])
	assert_eq(_table.sides[1].get_child_count(), 0)


func test_it_link_06_net_03_leaving_before_it_opens() -> void:
	await _table.open(1)
	var network := _table.sides[1]
	network.host_room(WebSocketTransport.new(), "P1")
	network.leave_room()
	await wait_seconds(0.15)
	assert_eq(network.room.code, "")
	assert_true(network.multiplayer.multiplayer_peer is OfflineMultiplayerPeer)


func test_it_link_07_menu_01_host_cannot_be_reached() -> void:
	var service := LonelyService.new()
	var transport: WebRtcTransport = add_child_autofree(WebRtcTransport.new(service))
	transport.set_process(false)
	watch_signals(transport)
	transport.join("ABC234")
	for second in 59:
		transport._process(1.0)
	assert_signal_not_emitted(transport, "failed")

	# A new host gets the whole minute again
	service.round_number = 2
	service.reconnect()
	for second in 59:
		transport._process(1.0)
	assert_signal_not_emitted(transport, "failed")
	for second in 2:
		transport._process(1.0)
	assert_signal_emitted_with_parameters(transport, "failed", [RefuseReasons.CONNECTION_FAILED])


func test_it_link_08_net_14_service_closed_the_room() -> void:
	var service := LonelyService.new()
	_table.new_transport = func() -> Transport: return WebRtcTransport.new(service)
	await _table.open(0)
	var network := _table.sides[HOST]
	assert_false(network.room.is_closed)

	service.refused.emit(RefuseReasons.ROOM_NOT_FOUND)
	assert_true(network.room.is_closed)
	assert_true(network.is_host(), "the game goes on")
	assert_eq(_table.refusals, [])


func test_it_link_10_menu_01_every_attempt_fails_by_itself() -> void:
	var transport := _join_lonely()
	for attempt in 7:
		for second in 10:
			transport._process(1.0)
		transport.lost_host()
	assert_signal_emitted_with_parameters(transport, "failed", [RefuseReasons.CONNECTION_FAILED])


func test_it_link_11_net_11_a_lost_connection_gets_a_whole_minute() -> void:
	var transport := _join_lonely()
	for second in 50:
		transport._process(1.0)
	_connect_now(transport)
	transport.lost_host()
	for second in 59:
		transport._process(1.0)
	assert_signal_not_emitted(transport, "failed")


func test_it_link_12_net_14_refused_while_still_connected() -> void:
	# The room may still be there, so the way back isn't forgotten
	var transport := _join_lonely()
	_connect_now(transport)
	transport.service.refused.emit(RefuseReasons.ROOM_FULL)
	assert_signal_not_emitted(transport, "closed")
	assert_signal_not_emitted(transport, "failed", "they can play on")
	transport.lost_host()
	assert_signal_emitted_with_parameters(transport, "failed", [RefuseReasons.ROOM_FULL])


## Someone who is waiting for a host that can't be reached.
func _join_lonely() -> WebRtcTransport:
	var transport: WebRtcTransport = add_child_autofree(WebRtcTransport.new(LonelyService.new()))
	transport.set_process(false)
	watch_signals(transport)
	transport.join("ABC234")
	return transport


## As if they got through to the host: a server always counts as connected.
func _connect_now(transport: WebRtcTransport) -> void:
	transport._peer = WebRTCMultiplayerPeer.new()
	transport._peer.create_server()
	transport._process(0.1)
