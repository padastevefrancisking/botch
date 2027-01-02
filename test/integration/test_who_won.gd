extends GutTest
## IT-CONN: who won, when people were away at the end and the host has changed since (PLAY-13). Side
## 0 is the host and the Storyteller, and the players are 1 Imp, 2 Poisoner, 3 Monk, 4 Undertaker,
## 5 Slayer.

const HOST := OnlineTable.HOST
const IMP := 1
const POISONER := 2
const MONK := 3
const UNDERTAKER := 4
const SLAYER := 5
const ROLE_IDS := [Roles.IMP, Roles.POISONER, Roles.MONK, Roles.UNDERTAKER, Roles.SLAYER]

const OK := RefuseReasons.NONE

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


func test_it_conn_35_play_13_new_host_was_away_when_someone_won() -> void:
	await _start()
	await _lose_connection(IMP)
	await _lose_connection(MONK)
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.GOOD})
	var told := _listen([IMP, POISONER, MONK])
	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(IMP, [POISONER, MONK, UNDERTAKER, SLAYER])
	assert_eq(told[IMP].back(), StopReasons.GOOD_WON)
	assert_eq(told[MONK].back(), StopReasons.GOOD_WON)
	assert_eq(told[POISONER], [], "they saw who won")


func test_it_conn_45_play_13_who_saw_the_end_returns_last() -> void:
	await _start()
	await _lose_connection(IMP)
	await _lose_connection(MONK)
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	assert_eq(await _table.send(HOST, RequestKinds.BACK_TO_LOBBY), OK)
	var told := _listen([IMP, MONK])

	# The others take longer to find the new host
	var late: FakeService.FakeTransport = _table.sides[POISONER]._transport
	for side: int in [POISONER, UNDERTAKER, SLAYER]:
		_service.order.erase(_table.sides[side]._transport)
	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(IMP, [MONK])
	for side: int in [IMP, MONK]:
		assert_eq(told[side], [StopReasons.HOST_LEFT], "nobody here knows yet")

	_service.bring_back(late)
	await _table.until(func() -> bool: return _table.id(POISONER) != &"")
	await _table.settle()
	for side: int in [IMP, MONK]:
		assert_eq(told[side], [StopReasons.HOST_LEFT, StopReasons.EVIL_WON])


func test_it_conn_46_net_04_nonsense_about_who_won() -> void:
	await _start()
	var game_id := _table.host_room().game_id
	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(IMP, [POISONER, MONK, UNDERTAKER, SLAYER])
	var host := _table.sides[IMP]
	var member := host.room.member_by_id(_table.id(POISONER))
	var good := {"game_id": game_id, "undone_wins": 0, "winner": Winners.GOOD}
	for known: Variant in [
		null,
		5,
		{},
		{"game_id": game_id},
		good.merged({"game_id": game_id + 1}, true),
		good.merged({"undone_wins": "Ana"}, true),
		good.merged({"winner": "Ana"}, true),
	]:
		host._hear_who_won(member, known)
		assert_eq(host.room.last_winner, Winners.NONE)

	# Of two who know as much, the first one is believed
	host._hear_who_won(member, good)
	host._hear_who_won(member, good.merged({"winner": Winners.EVIL}, true))
	assert_eq(host.room.last_winner, Winners.GOOD)


func test_it_conn_47_play_13_an_answer_about_an_older_game() -> void:
	await _start()
	var old_game := _table.host_room().game_id
	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(IMP, [POISONER, MONK, UNDERTAKER, SLAYER])
	var host := _table.sides[IMP]
	var member := host.room.member_by_id(_table.id(POISONER))
	host.room.game_id = old_game + 1
	host._hear_who_won(member, {"game_id": old_game, "undone_wins": 0, "winner": Winners.GOOD})
	assert_eq(host.room.last_winner, Winners.NONE, "another game has been played since")


func test_it_conn_48_play_13_away_while_a_win_is_undone() -> void:
	await _start()
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.GOOD})
	var monk := _table.sides[MONK]._transport
	await _lose_connection(MONK)
	_service.order.erase(monk)
	await _undo()
	var told := _listen([IMP, POISONER, MONK])
	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(IMP, [POISONER, UNDERTAKER, SLAYER])
	_service.bring_back(monk)
	await _table.until(func() -> bool: return _table.id(MONK) != &"")
	await _table.settle()
	for side: int in [IMP, POISONER, MONK]:
		assert_eq(told[side], [StopReasons.HOST_LEFT], "that win was undone")


func test_it_conn_49_play_13_someone_wins_after_a_win_was_undone() -> void:
	await _start()
	await _lose_connection(MONK)
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.GOOD})
	await _undo()
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	var told := _listen([MONK])
	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(IMP, [POISONER, MONK, UNDERTAKER, SLAYER])
	assert_eq(told[MONK], [StopReasons.EVIL_WON])


func test_it_conn_50_play_13_new_host_was_away_while_a_win_was_undone() -> void:
	await _start()
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.GOOD})
	await _lose_connection(IMP)
	await _undo()
	var told := _listen([IMP, POISONER, SLAYER])
	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(IMP, [POISONER, MONK, UNDERTAKER, SLAYER])
	for side: int in [IMP, POISONER, SLAYER]:
		assert_eq(told[side], [StopReasons.HOST_LEFT], "the others saw that it was undone")


func test_it_conn_51_play_13_only_the_old_host_saw_the_end() -> void:
	await _start()
	var old_host := _table.sides[HOST]._transport
	for side: int in [IMP, POISONER, MONK, UNDERTAKER, SLAYER]:
		await _lose_connection(side)
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	var told := _listen([IMP, POISONER])
	_service.lose([old_host])
	# Not with until_hosted_by, as the old host still thinks that they host
	await _table.until(func() -> bool: return told[IMP].size() == 1 and told[POISONER].size() == 1)
	# Every side shares one GameManager here, and the new host has cleared it. Put back what the old
	# host's own computer would still show
	_table.view(HOST)._state["winner"] = Winners.EVIL
	_service.bring_back(old_host)
	await _table.until_hosted_by(IMP, [HOST, POISONER, MONK, UNDERTAKER, SLAYER])
	for side: int in [IMP, POISONER]:
		assert_eq(told[side], [StopReasons.HOST_LEFT, StopReasons.EVIL_WON])


func test_it_conn_52_play_13_told_about_the_undo_before_the_win() -> void:
	await _start()
	await _lose_connection(IMP)
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.GOOD})
	var monk := _table.sides[MONK]._transport
	await _lose_connection(MONK)
	_service.order.erase(monk)
	await _undo()
	var told := _listen([IMP, POISONER, MONK])
	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(IMP, [POISONER, UNDERTAKER, SLAYER])
	_service.bring_back(monk)
	await _table.until(func() -> bool: return _table.id(MONK) != &"")
	await _table.settle()
	for side: int in [IMP, POISONER, MONK]:
		assert_eq(told[side], [StopReasons.HOST_LEFT], "once, and without a winner")


func test_it_conn_53_play_13_told_about_the_undone_win_first() -> void:
	await _start()
	await _lose_connection(IMP)
	await _lose_connection(UNDERTAKER)
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.GOOD})
	await _lose_connection(MONK)
	await _undo()
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	var late: Array[Transport] = []
	for side: int in [POISONER, SLAYER]:
		late.append(_table.sides[side]._transport)
		_service.order.erase(late.back())
	var told := _listen([IMP, POISONER, MONK, UNDERTAKER])
	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(IMP, [MONK, UNDERTAKER])
	late.map(_service.bring_back)
	await _table.until_hosted_by(IMP, [POISONER, MONK, UNDERTAKER, SLAYER])
	for side: int in [IMP, MONK, UNDERTAKER]:
		assert_eq(told[side].back(), StopReasons.EVIL_WON)
	assert_eq(told[POISONER], [], "they saw who won")


func test_it_conn_54_play_13_new_host_believes_in_an_undone_win() -> void:
	await _start()
	await _lose_connection(SLAYER)
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.GOOD})
	await _lose_connection(IMP)
	await _undo()
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	var told := _listen([IMP, POISONER, SLAYER])
	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(IMP, [POISONER, MONK, UNDERTAKER, SLAYER])
	for side: int in [IMP, SLAYER]:
		assert_eq(told[side].back(), StopReasons.EVIL_WON)
	assert_eq(told[POISONER], [], "they saw who won")


func test_it_conn_55_play_13_the_other_side_won_meanwhile() -> void:
	await _start()
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.GOOD})
	await _lose_connection(MONK)
	await _undo()
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	var told := _listen([MONK])
	assert_eq(await _table.send(HOST, RequestKinds.BACK_TO_LOBBY), OK)
	_table.sides[MONK]._transport.open_as_client()
	await _table.until(func() -> bool: return _table.id(MONK) != &"")
	await _table.settle()
	assert_eq(told[MONK], [StopReasons.EVIL_WON])


func test_it_conn_56_net_04_a_stranger_makes_up_a_winner() -> void:
	await _start()
	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(IMP, [POISONER, MONK, UNDERTAKER, SLAYER])
	var stranger := await _table.join("Stranger")
	var told := _listen([IMP, POISONER])
	await _lose_connection(stranger)
	# A modified game could say anything about the game that the room shows
	_table.sides[stranger].room.last_winner = Winners.EVIL
	_table.sides[stranger]._transport.open_as_client()
	await _table.until(func() -> bool: return _table.id(stranger) != &"")
	await _table.settle()
	assert_eq(_table.host_room().last_winner, Winners.NONE)
	for side: int in [IMP, POISONER]:
		assert_eq(told[side], [])


## The Storyteller takes back the last step.
func _undo() -> void:
	var data := {"number": _table.view(HOST).undo()["number"]}
	assert_eq(await _table.send(HOST, RequestKinds.UNDO, data), OK)


## What each of [param sides] is told about how the game ended, in order.
func _listen(sides: Array) -> Dictionary:
	var out := {}
	for side: int in sides:
		out[side] = []
		_table.sides[side].game_stopped.connect(out[side].append)
	return out


## [param side]'s internet fails, but their game stays open and keeps trying to return.
func _lose_connection(side: int) -> void:
	var member := _table.host_room().member_by_id(_table.id(side))
	_table.sides[side]._close_peer()
	_table.sides[side]._on_host_lost()
	await _table.until(func() -> bool: return not member.is_online)
	await _table.settle()
