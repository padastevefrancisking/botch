extends GutTest
## IT-GSETUP: the Storyteller seating players and giving out roles before the game (LOB-04).
## Starts with 7 players: 5 Townsfolk, 0 Outsiders, 1 Minion, 1 Demon.

var _setup: GameSetup


func before_each() -> void:
	_setup = GameSetup.new()
	for i in 7:
		_add(i)


func after_each() -> void:
	GameManager.reset()


func _add(i: int) -> void:
	_setup.add_seat(Seat.new(StringName("id%d" % i), "Player %d" % i, 100 + i))


func _assign(position: int, id: StringName) -> void:
	_setup.assign(_setup.seats[position], RoleDef.load_by_id(id))


func _needed() -> Array:
	return _setup.needed().values()


func _fill() -> void:
	var ids: Array[StringName] = [
		Roles.CHEF, Roles.EMPATH, Roles.MONK, Roles.DRUNK, Roles.SAINT, Roles.BARON, Roles.IMP
	]
	for i in ids.size():
		_assign(i, ids[i])


func test_it_gsetup_01_rule_07_baron_changes_the_counts_at_once() -> void:
	watch_signals(_setup)
	_assign(0, Roles.BARON)
	assert_eq(_needed(), [3, 2, 1, 1])
	assert_signal_emit_count(_setup, "changed", 1)

	_add(7)
	assert_eq(_needed(), [3, 3, 1, 1], "an 8th player joins")
	_setup.assign(_setup.seats[0], null)
	assert_eq(_needed(), [5, 1, 1, 1], "the Baron is taken back")


func test_it_gsetup_02_baron_leaving_with_their_seat_undoes_the_counts() -> void:
	_fill()
	assert_true(_setup.can_start())

	_setup.remove_seat(_setup.seats[5])
	assert_eq(_needed(), [3, 1, 1, 1])
	assert_false(_setup.can_start())


func test_it_gsetup_03_rule_04_taking_someones_role_swaps_them() -> void:
	_assign(0, Roles.CHEF)
	_assign(1, Roles.IMP)
	_assign(0, Roles.IMP)
	assert_eq(_setup.seats[0].role.id, Roles.IMP)
	assert_eq(_setup.seats[1].role.id, Roles.CHEF)

	_assign(0, Roles.IMP)
	assert_eq(_setup.seats[0].role.id, Roles.IMP, "giving them the same role changes nothing")

	_assign(2, Roles.IMP)
	assert_null(_setup.seats[0].role, "nothing to swap with")


func test_it_gsetup_04_players_start_in_their_seats_with_their_roles() -> void:
	_fill()
	_setup.move_seat(_setup.seats[6], 0)
	GameManager.start_from(_setup)
	GameManager.prepare()

	var imp := GameManager.players[0]
	assert_eq([imp.id, imp.seat_no, imp.peer_id], [&"id6", 0, 106])
	assert_eq(imp.role.id, Roles.IMP)
	assert_eq(GameManager.players[1].role.id, Roles.CHEF)

	var drunk := GameManager.player_by_id(&"id3")
	assert_eq(drunk.shown_role.team, Teams.Kind.TOWNSFOLK)
	assert_ne(drunk.shown_role.id, Roles.CHEF, "in play already")


func test_it_gsetup_05_everyone_needs_a_role() -> void:
	_fill()
	_setup.assign(_setup.seats[0], null)
	assert_false(_setup.can_start())


func test_it_gsetup_06_random_games_are_always_legal() -> void:
	var script := RoleDef.load_all()
	var with_baron := 0
	_setup.seats.clear()
	for count in range(1, 17):
		_add(count)
		for i in 30:
			_setup.randomize_roles(script)
			if _setup.can_start() != (count >= 5 and count <= 15):
				fail_test("%d players: %s" % [count, _setup.picked(Teams.Kind.OUTSIDER)])
			if _setup.roles().any(func(r: RoleDef) -> bool: return r.id == Roles.BARON):
				with_baron += 1
	assert_gt(with_baron, 0, "some of them had the Baron")


func test_it_gsetup_07_shuffling_keeps_the_storytellers_roles() -> void:
	_fill()
	_setup.assign(_setup.seats[0], null)
	var before := _ids()
	var moved := false
	for i in 20:
		_setup.shuffle_roles()
		moved = moved or _ids() != before
		var now := _ids()
		now.sort()
		var expected := before.duplicate()
		expected.sort()
		assert_eq(now, expected, "same roles, and still one player without")
	assert_true(moved, "but not always the same players")


func _ids() -> Array:
	return _setup.seats.map(func(s: Seat) -> String: return String(s.role.id) if s.role else "")
