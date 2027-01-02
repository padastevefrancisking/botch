# gdlint:disable=max-public-methods
extends GutTest
## IT-CONN: losing the connection and returning. Side 0 is the host and the
## Storyteller, and the players are 1 Imp, 2 Poisoner, 3 Monk, 4 Undertaker, 5 Slayer. In the tests
## about the Storyteller, side 6 is the Storyteller and the host watches.


## Remembers what everyone sends to get in.
class Listener:
	extends OnlineTable.NetworkScript

	var heard := []

	func _receive_join(display_name: Variant, secret: Variant, last_game: Variant) -> void:
		heard.append([display_name, secret, last_game])
		super(display_name, secret, last_game)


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


func test_it_conn_01_net_06_player_drops() -> void:
	await _start()
	var id := _table.id(MONK)
	await _table.drop(MONK)

	var seen := _table.sides[POISONER].room
	assert_false(seen.member_by_id(id).is_online, "everyone sees they are reconnecting")
	assert_eq(seen.game_setup.seats.size(), 5, "the seat is held")
	assert_false(GameManager.player_by_id(id).departed)


func test_it_conn_02_rule_40_demon_drops() -> void:
	await _start()
	await _table.drop(IMP)
	assert_eq(GameManager.winner, Winners.NONE)
	assert_eq(await _table.send(HOST, RequestKinds.NEXT_PHASE), OK)


func test_it_conn_03_net_06_marked_as_gone() -> void:
	await _start([Roles.IMP, Roles.SCARLET_WOMAN, Roles.MONK, Roles.UNDERTAKER, Roles.SLAYER])
	var imp := _member(IMP)
	await _table.drop(IMP)
	assert_eq(await _table.send(HOST, RequestKinds.MARK_GONE, imp), OK)
	assert_true(GameManager.player_by_id(imp["member"]).departed)
	assert_eq(_table.view(2).role_id(), Roles.IMP, "the Scarlet Woman takes over")
	assert_eq(GameManager.winner, Winners.NONE)

	# Nobody is left to take over from her
	var heir := _member(2)
	await _table.drop(2)
	await _table.send(HOST, RequestKinds.MARK_GONE, heir)
	assert_eq(_table.view(MONK).winner(), Winners.GOOD)


func test_it_conn_04_rule_40_marking_someone_who_is_here() -> void:
	await _start()
	assert_eq(await _table.send(HOST, RequestKinds.MARK_GONE, _member(MONK)), NOT_NOW)
	var teller := await _table.send(HOST, RequestKinds.MARK_GONE, _member(HOST))
	assert_eq(teller, RefuseReasons.BAD_REQUEST, "they don't play")
	assert_false(_table.player(MONK).departed)


func test_it_conn_05_net_06_player_leaves_on_purpose() -> void:
	await _start()
	var id := _table.id(IMP)
	_table.sides[IMP].leave_room()
	await _table.until(func() -> bool: return _table.id(IMP) == &"")
	await _table.settle()
	assert_true(GameManager.player_by_id(id).departed)
	assert_eq(_table.view(MONK).winner(), Winners.GOOD)
	assert_eq(_table.host_room().member_by_id(id), null)
	assert_false(_table.sides[IMP].saved.exists(), "there's nothing to return to")
	assert_eq(_table.refusals, [], "and nothing went wrong")


func test_it_conn_06_net_11_player_returns() -> void:
	await _start([Roles.IMP, Roles.POISONER, Roles.CHEF, Roles.UNDERTAKER, Roles.SLAYER])
	await _table.play_night({POISONER: [SLAYER]})
	var id := _table.id(3)
	var state: Dictionary = _table.view(3)._state
	var entries := _table.view(3).log_entries.map(
		func(e: LogEntry) -> Dictionary: return e.to_view()
	)
	assert_eq(
		entries.filter(func(e: Dictionary) -> bool: return e["kind"] == LogKinds.TOLD).size(), 1
	)

	await _table.drop(3)
	assert_eq(_table.view(3).role_id(), &"")
	await _table.bring_back(3)
	assert_eq(_table.id(3), id)
	assert_eq(_table.view(3)._state, state)
	assert_eq(
		_table.view(3).log_entries.map(func(e: LogEntry) -> Dictionary: return e.to_view()), entries
	)

	# And they can play on
	await _table.next_phase(Phases.NOMINATIONS)
	assert_eq(await _table.act(3, RequestKinds.NOMINATE, {"target": _table.id(IMP)}), OK)


func test_it_conn_07_net_11_returning_too_late() -> void:
	await _start()
	var monk := _member(MONK)
	await _table.drop(MONK)
	await _table.send(HOST, RequestKinds.MARK_GONE, monk)
	await _table.bring_back(MONK)

	var room := _table.sides[MONK].room
	assert_eq(room.spectators().map(func(m: Member) -> StringName: return m.id), [monk["member"]])
	await _table.next_phase(Phases.NOMINATIONS)
	var answer := await _table.act(MONK, RequestKinds.NOMINATE, {"target": _table.id(IMP)})
	assert_eq(answer, RefuseReasons.NOT_ALLOWED)


func test_it_conn_08_net_11_returning_while_awake() -> void:
	await _start()
	await _table.send(HOST, RequestKinds.WAKE_NEXT)
	await _table.drop(POISONER)
	await _table.bring_back(POISONER)
	assert_eq(_table.view(POISONER).awake()["pick_count"], 1)
	var targets := {"targets": [_table.id(MONK)]}
	assert_eq(await _table.act(POISONER, RequestKinds.PICK, targets), OK)


func test_it_conn_09_rule_23_dropping_with_a_raised_hand() -> void:
	await _start()
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.act(MONK, RequestKinds.NOMINATE, {"target": _table.id(IMP)})
	await _table.send(MONK, RequestKinds.RAISE_HAND)
	await _table.drop(MONK)
	await _table.send(HOST, RequestKinds.NEXT_PHASE)
	assert_eq(GameManager.day.votes[0].final_count, 1)


func test_it_conn_10_net_13_storyteller_drops() -> void:
	await _start_with_other_storyteller()
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.drop(TELLER)
	assert_true(GameManager.timer.paused)
	assert_true(_table.view(MONK).is_timer_paused())
	assert_true(_table.sides[MONK].room.is_waiting())
	assert_eq(await _table.act(MONK, RequestKinds.NOMINATE, {"target": _table.id(IMP)}), NOT_NOW)


func test_it_conn_11_net_13_storyteller_returns() -> void:
	await _start_with_other_storyteller()
	await _table.next_phase(Phases.TALKS)
	await _table.drop(TELLER)
	var left := GameManager.timer.time_left
	await _table.bring_back(TELLER)
	assert_almost_eq(GameManager.timer.time_left, left, 0.5)
	assert_false(GameManager.timer.paused)
	assert_eq(_table.view(TELLER).grimoire().size(), 5)
	assert_eq(await _table.send(TELLER, RequestKinds.NEXT_PHASE), OK)

	# If they had paused the timer themselves, it stays paused
	await _table.send(TELLER, RequestKinds.PAUSE_TIMER, {"is_paused": true})
	await _table.drop(TELLER)
	await _table.bring_back(TELLER)
	assert_true(GameManager.timer.paused)


func test_it_conn_15_net_05_spectator_drops() -> void:
	await _start()
	var late: int = await _table.join("Late")
	await _table.drop(late)
	assert_eq(_table.sides[MONK].room.members.size(), 6)
	assert_eq(GameManager.phase, Phases.FIRST_NIGHT)


func test_it_conn_16_net_14_service_is_down() -> void:
	await _start()
	_service.is_up = false
	assert_eq(await _table.send(HOST, RequestKinds.NEXT_PHASE), OK)
	await _table.drop(MONK)
	await _table.bring_back(MONK)
	assert_eq(_table.refusals.back(), [MONK, &"", RefuseReasons.CONNECTION_FAILED])

	_service.is_up = true
	await _table.bring_back(MONK)
	assert_eq(_table.view(MONK).role_id(), Roles.MONK, "they can still try again")


func test_it_conn_18_net_11_nobody_returns_as_someone_else() -> void:
	await _start()
	var monk_id := _table.id(MONK)
	await _table.drop(MONK)

	# Knowing the Monk's public id and name isn't enough
	_table.sides[MONK].saved.secret = String(monk_id)
	_table.sides[MONK].saved.store()
	await _table.bring_back(MONK)
	assert_ne(_table.id(MONK), monk_id)
	assert_eq(_table.view(MONK).role_id(), &"")
	assert_false(_table.host_room().member_by_id(monk_id).is_online)


func test_it_conn_19_net_11_old_connection_still_looks_open() -> void:
	await _start()
	var id := _table.id(MONK)
	var twin := _table._add_side()
	twin.saved.code = FakeService.CODE
	twin.saved.secret = _table.sides[MONK]._secret
	twin.saved.store()
	await _table.bring_back(6)

	assert_eq(twin.my_id, id)
	assert_eq(twin.view.role_id(), Roles.MONK)
	assert_eq(_table.host_room().members.size(), 6, "one person, not two")
	await _table.until(func() -> bool: return _table.id(MONK) == &"")
	assert_true(_table.host_room().member_by_id(id).is_online)


func test_it_conn_22_net_05_spectator_returns() -> void:
	await _start()
	await _table.next_phase(Phases.TALKS)
	var late: int = await _table.join("Late")
	var state: Dictionary = _table.view(late)._state
	var log_size := _table.view(late).log_entries.size()
	assert_gt(log_size, 0)

	await _table.drop(late)
	await _table.bring_back(late)
	assert_eq(_table.view(late)._state, state)
	assert_eq(_table.view(late).log_entries.size(), log_size)
	assert_true(_table.view(late).has_timer())

	await _table.act(MONK, RequestKinds.CLAIM, {"target": _table.id(IMP)})
	assert_eq(_table.view(late).log_entries.back().kind, LogKinds.CLAIMED)


func test_it_conn_23_net_05_net_11_marked_as_gone_while_awake() -> void:
	await _start()
	await _table.send(HOST, RequestKinds.WAKE_NEXT)
	assert_eq(_table.view(POISONER).awake()["pick_count"], 1)
	var poisoner := _member(POISONER)
	await _table.drop(POISONER)
	await _table.send(HOST, RequestKinds.MARK_GONE, poisoner)
	await _table.bring_back(POISONER)

	# They know what any spectator knows, and no more
	var view := _table.view(POISONER)
	assert_eq(view.phase(), Phases.FIRST_NIGHT)
	assert_eq(view.role_id(), &"")
	assert_eq(view.awake(), {})
	assert_true(view.log_entries.all(func(e: LogEntry) -> bool: return e.is_public))


func test_it_conn_26_net_11_a_wrong_code_keeps_the_way_back() -> void:
	await _start()
	var id := _table.id(MONK)
	await _table.drop(MONK)
	_table.sides[MONK].join_room(_service.transport(), "WRONG2", "P3")
	assert_eq(_table.refusals.back(), [MONK, &"", RefuseReasons.ROOM_NOT_FOUND])
	assert_true(_table.sides[MONK].saved.exists())
	await _table.bring_back(MONK)
	assert_eq(_table.id(MONK), id)
	assert_eq(_table.view(MONK).role_id(), Roles.MONK)

	# Once their own room is gone, there's nothing to return to
	await _table.drop(MONK)
	_service.order.clear()
	await _table.bring_back(MONK)
	assert_eq(_table.refusals.back(), [MONK, &"", RefuseReasons.ROOM_NOT_FOUND])
	assert_false(_table.sides[MONK].saved.exists())


func test_it_conn_27_net_08_the_host_cannot_pass_for_a_player() -> void:
	_table.network_script = Listener
	await _start()
	var monk := _table.sides[MONK]
	var identity := monk._transport.identity
	var heard: Array = _table.sides[HOST].heard
	assert_eq(heard.size(), 5)
	assert_eq(heard[MONK - 1].slice(0, 2), ["P3", monk._secret])
	assert_false(var_to_str(heard).contains(monk._service_secret))
	assert_false(var_to_str(heard).contains(identity))

	# All that a host ever learns about them
	var fake := _table._add_side()
	fake.saved.code = FakeService.CODE
	fake.saved.display_name = "P3"
	fake.saved.secret = monk._secret
	fake.saved.store()
	fake.return_to_room(_service.transport())
	assert_ne(fake._transport.identity, identity)
	assert_ne(monk._service_secret, monk._secret)
	fake._close_room()

	# But the service has to know them when they return themselves
	await _table.drop(MONK)
	await _table.bring_back(MONK)
	assert_eq(monk._transport.identity, identity)


func test_it_conn_33_net_11_room_saved_by_an_older_game() -> void:
	await _start()
	var id := _table.id(MONK)
	await _table.drop(MONK)
	var file := ConfigFile.new()
	file.load(_table.sides[MONK].saved.path)
	file.erase_section_key(SavedRoom.SECTION, "service_secret")
	file.save(_table.sides[MONK].saved.path)

	await _table.bring_back(MONK)
	assert_eq(_table.id(MONK), id)
	assert_eq(_table.view(MONK).role_id(), Roles.MONK)

	# From now on the service knows them too
	var identity := _table.sides[MONK]._transport.identity
	await _table.drop(MONK)
	await _table.bring_back(MONK)
	assert_eq(_table.sides[MONK]._transport.identity, identity)
