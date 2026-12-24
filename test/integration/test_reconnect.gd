extends GutTest
## IT-CONN: losing the connection. Side 0 is the host and the Storyteller, and the players are
## 1 Imp, 2 Poisoner, 3 Monk, 4 Undertaker, 5 Slayer.

const IMP := 1
const ROLE_IDS := [Roles.IMP, Roles.POISONER, Roles.MONK, Roles.UNDERTAKER, Roles.SLAYER]

var _table: OnlineTable


func before_each() -> void:
	_table = add_child_autofree(OnlineTable.new())
	await _table.open(5)
	await _table.start_game(ROLE_IDS)


func after_each() -> void:
	await _table.close()


func test_it_conn_01_net_06_player_drops() -> void:
	var id := _table.id(IMP)
	_table.sides[IMP].leave_room()
	await _table.until(func() -> bool: return not _table.host_room().member_by_id(id).is_online)
	await _table.settle()

	var seen := _table.sides[2].room
	assert_false(seen.member_by_id(id).is_online, "everyone sees they are reconnecting")
	assert_eq(seen.game_setup.seats.size(), 5, "the seat is held")
	assert_false(GameManager.player_by_id(id).departed)
	assert_eq(GameManager.winner, Winners.NONE)


func test_it_conn_15_net_05_spectator_drops() -> void:
	var late: int = await _table.join("Late")
	_table.sides[late].leave_room()
	await _table.until(func() -> bool: return _table.host_room().members.size() == 6)
	await _table.settle()
	assert_eq(_table.sides[2].room.members.size(), 6)
	assert_eq(GameManager.phase, Phases.FIRST_NIGHT)
