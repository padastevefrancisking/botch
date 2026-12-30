extends GutTest
## IT-CONN: changing host, and going back to the lobby. Side 0 is the host and the
## Storyteller, and the players are 1 Imp, 2 Poisoner, 3 Monk, 4 Undertaker, 5 Slayer. In the tests
## about the Storyteller, side 6 is the Storyteller and the host watches.

const HOST := OnlineTable.HOST
const IMP := 1
const POISONER := 2
const MONK := 3
const UNDERTAKER := 4
const SLAYER := 5
const TELLER := 6
const ROLE_IDS := [Roles.IMP, Roles.POISONER, Roles.MONK, Roles.UNDERTAKER, Roles.SLAYER]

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


func _start(role_ids := ROLE_IDS) -> void:
	await _table.open(5)
	await _table.start_game(role_ids)


func _start_with_other_storyteller() -> void:
	await _table.open(6)
	await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(TELLER)})
	await _table.send(HOST, RequestKinds.LEAVE_SEAT)
	await _table.start_game(ROLE_IDS)


func _member(side: int) -> Dictionary:
	return {"member": _table.id(side)}


func test_it_conn_12_net_13_host_ends_the_game() -> void:
	await _start_with_other_storyteller()
	var teller := _table.id(TELLER)
	assert_eq(await _table.send(HOST, RequestKinds.BACK_TO_LOBBY), NOT_NOW, "nobody is away")

	await _table.drop(TELLER)
	watch_signals(_table.sides[MONK])
	assert_eq(
		await _table.send(MONK, RequestKinds.BACK_TO_LOBBY), RefuseReasons.NOT_ALLOWED, "not theirs"
	)
	assert_eq(await _table.send(HOST, RequestKinds.BACK_TO_LOBBY), OK)
	assert_signal_emitted_with_parameters(
		_table.sides[MONK], "game_stopped", [StopReasons.HOST_ENDED_IT]
	)
	for side: int in [HOST, MONK]:
		assert_false(_table.sides[side].room.is_playing)
		assert_eq(_table.sides[side].room.storyteller_id, &"", "that spot isn't held")
		assert_eq(_table.sides[side].room.members.size(), 7)
		var seats := _table.sides[side].room.game_setup.seats
		assert_eq(seats.back().player_id, teller, "but they are, as a player")
		assert_eq(_table.view(side).role_id(), &"")
		assert_eq(_table.view(side).log_entries, [])
		assert_eq(_table.view(side).winner(), Winners.NONE)
	assert_eq(_table.host_room().game_setup.roles(), [], "roles are given out again")


func test_it_conn_13_net_08_host_leaves_mid_game() -> void:
	await _start()
	for side: int in [IMP, MONK]:
		watch_signals(_table.sides[side])
	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(IMP, [POISONER, MONK, UNDERTAKER, SLAYER])
	for side: int in [IMP, MONK]:
		assert_signal_emitted_with_parameters(
			_table.sides[side], "game_stopped", [StopReasons.HOST_LEFT]
		)
		assert_false(_table.sides[side].room.is_playing)
		assert_eq(_table.view(side).role_id(), &"")
		assert_eq(_table.view(side).log_entries, [])
		assert_eq(_table.sides[side].room.game_setup.seats.size(), 5)


func test_it_conn_14_net_08_old_host_returns() -> void:
	await _start()
	var old_id := _table.id(HOST)
	var old_look := _table.host_room().member_by_id(old_id).look
	var old_host := _service.order[0]
	_service.lose([old_host])
	await _table.until(_table.sides[IMP].is_host)
	# Every side shares one GameManager here, and the new host has cleared it. Put something back, as
	# the old host's own computer would still have its game
	GameManager.phase = Phases.DAWN
	_service.bring_back(old_host)
	await _table.until_hosted_by(IMP, [HOST, POISONER, MONK, UNDERTAKER, SLAYER])

	assert_false(_table.sides[HOST].is_host())
	assert_eq(_table.id(HOST), old_id)
	assert_eq(_table.host_room().member_by_id(old_id).look, old_look)
	assert_eq(_table.view(HOST).grimoire(), [], "their old game is gone")
	assert_ne(GameManager.phase, Phases.DAWN, "cleared on their computer too")
	assert_eq(_table.host_room().members.back().id, old_id, "last in line")
	assert_eq(
		await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, _member(HOST)),
		RefuseReasons.NOT_ALLOWED
	)


func test_it_conn_17_net_08_two_hosts_gone_at_once() -> void:
	await _start()
	_table.sides[POISONER].seconds_to_return = 0.5
	_table.switch_off(_service, [HOST, IMP])
	await _table.until_hosted_by(POISONER, [MONK, UNDERTAKER, SLAYER])
	assert_eq(_table.host_room().members.size(), 4 + 1, "the Imp may still find the new host")
	await _table.until(func() -> bool: return _table.host_room().members.size() == 4)
	await _table.settle()
	assert_eq(_table.sides[MONK].room.game_setup.seats.size(), 4)


func test_it_conn_20_net_08_no_start_while_people_are_still_returning() -> void:
	await _table.open(6)
	_table.switch_off(_service, [HOST, 6])
	await _table.until_hosted_by(1, [2, 3, 4, 5])
	await _table.send(1, RequestKinds.GIVE_STORYTELLER, _member(1))
	await _table.send(1, RequestKinds.RANDOM_ROLES)
	assert_eq(await _table.send(1, RequestKinds.START_GAME), NOT_NOW)


func test_it_conn_21_net_08_back_to_the_lobby_after_a_game() -> void:
	await _start()
	watch_signals(_table.sides[MONK])
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.GOOD})
	assert_eq(await _table.send(HOST, RequestKinds.BACK_TO_LOBBY), OK)
	assert_signal_not_emitted(_table.sides[MONK], "game_stopped", "it was finished")
	assert_eq(_table.view(MONK).winner(), Winners.NONE)

	# The same room plays again
	await _table.start_game(ROLE_IDS)
	assert_eq(_table.view(MONK).role_id(), Roles.MONK)
	await _table.next_phase(Phases.TALKS)
	assert_true(_table.view(MONK).has_timer())


func test_it_conn_24_rule_13_the_host_forgets_the_old_timer() -> void:
	await _start_with_other_storyteller()
	await _table.next_phase(Phases.TALKS)
	assert_true(_table.view(HOST).has_timer())
	await _table.drop(TELLER)
	assert_eq(await _table.send(HOST, RequestKinds.BACK_TO_LOBBY), OK)

	# The next game shows no time while it's being prepared
	for side: int in [HOST, MONK]:
		assert_false(_table.view(side).has_timer())


func test_it_conn_28_play_13_host_leaves_after_someone_won() -> void:
	await _start()
	await _lose_connection(MONK)
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	for side: int in [IMP, POISONER, MONK]:
		watch_signals(_table.sides[side])
	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(IMP, [POISONER, MONK, UNDERTAKER, SLAYER])
	for side: int in [IMP, POISONER]:
		assert_signal_not_emitted(_table.sides[side], "game_stopped", "they saw who won")
	assert_signal_emitted_with_parameters(
		_table.sides[MONK], "game_stopped", [StopReasons.EVIL_WON]
	)


func test_it_conn_29_play_13_away_while_the_game_ends() -> void:
	await _start()
	await _lose_connection(MONK)
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.GOOD})
	assert_eq(await _table.send(HOST, RequestKinds.BACK_TO_LOBBY), OK)
	watch_signals(_table.sides[MONK])
	_table.sides[MONK]._transport.open_as_client()
	await _table.until(func() -> bool: return _table.id(MONK) != &"")
	await _table.settle()
	assert_signal_emitted_with_parameters(
		_table.sides[MONK], "game_stopped", [StopReasons.GOOD_WON]
	)

	# Nobody wins the next one, whoever won before
	await _table.start_game(ROLE_IDS)
	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(IMP, [POISONER, MONK, UNDERTAKER, SLAYER])
	assert_signal_emitted_with_parameters(
		_table.sides[MONK], "game_stopped", [StopReasons.HOST_LEFT]
	)


func test_it_conn_34_play_13_new_host_missed_the_last_game() -> void:
	await _table.open(6)
	await _table.send(6, RequestKinds.LEAVE_SEAT)
	await _table.start_game(ROLE_IDS)
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.GOOD})
	await _lose_connection(IMP)
	_table.sides[HOST].seconds_to_return = 0.2
	await _table.send(HOST, RequestKinds.BACK_TO_LOBBY)
	await _table.until(func() -> bool: return _table.host_room().members.size() == 6)

	# The next game goes on without them, and then they have to host
	await _table.send(6, RequestKinds.TAKE_SEAT)
	for i in ROLE_IDS.size():
		var data := {"member": _table.id(i + 2), "role": ROLE_IDS[i]}
		await _table.send(HOST, RequestKinds.ASSIGN_ROLE, data)
	assert_eq(await _table.send(HOST, RequestKinds.START_GAME), OK)
	watch_signals(_table.sides[MONK])
	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(IMP, [POISONER, MONK, UNDERTAKER, SLAYER, 6])
	assert_signal_emitted_with_parameters(
		_table.sides[MONK], "game_stopped", [StopReasons.HOST_LEFT]
	)


## [param side]'s internet fails, but their game stays open and keeps trying to return.
func _lose_connection(side: int) -> void:
	var member := _table.host_room().member_by_id(_table.id(side))
	_table.sides[side]._close_peer()
	_table.sides[side]._on_host_lost()
	await _table.until(func() -> bool: return not member.is_online)
	await _table.settle()
