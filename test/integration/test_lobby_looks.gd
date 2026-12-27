extends GutTest
## IT-LOB: everyone having a character of their own (LOB-09). Side 0 is the host and the
## Storyteller.

const HOST := OnlineTable.HOST

var _table: OnlineTable
var _service: FakeService


func before_each() -> void:
	_service = FakeService.new()
	_table = add_child_autofree(OnlineTable.new())
	_table.new_transport = _service.transport


func after_each() -> void:
	await _table.close()


func test_it_lob_20_lob_09_two_want_the_same_character() -> void:
	await _table.open(2)
	var wanted := _free_look()
	var before := _look(2)
	# Both ask before either hears back
	_table.sides[1].request(RequestKinds.SET_LOOK, {"look": wanted})
	_table.sides[2].request(RequestKinds.SET_LOOK, {"look": wanted})
	await _table.settle()

	assert_eq(_table.refusals.size(), 1)
	var refused_side: int = _table.refusals[0][0]
	assert_eq(_table.refusals[0].slice(1), [RequestKinds.SET_LOOK, RefuseReasons.LOOK_TAKEN])
	assert_eq(_look(3 - refused_side), wanted)
	assert_ne(_look(refused_side), wanted)
	if refused_side == 2:
		assert_eq(_look(2), before)
	_assert_same_for_everyone()


func test_it_lob_21_lob_09_impossible_characters() -> void:
	await _table.open(2)
	var before := _looks()
	for wanted: Variant in ["Nobody", "", "../Boy", 7, null, ["Boy"]]:
		var reason := await _table.send(1, RequestKinds.SET_LOOK, {"look": wanted})
		assert_eq(reason, RefuseReasons.BAD_REQUEST, str(wanted))
	assert_eq(await _table.send(1, RequestKinds.SET_LOOK), RefuseReasons.BAD_REQUEST)
	var taken := {"look": _look(2)}
	assert_eq(await _table.send(1, RequestKinds.SET_LOOK, taken), RefuseReasons.LOOK_TAKEN)
	assert_eq(_looks(), before)
	var own := {"look": before[1]}
	assert_eq(await _table.send(1, RequestKinds.SET_LOOK, own), RefuseReasons.NONE)

	# Nobody can choose for someone else, not even the host
	var free := _free_look()
	await _table.send(HOST, RequestKinds.SET_LOOK, {"look": free, "member": _table.id(1)})
	assert_eq(_looks(), [free, before[1], before[2]])


func test_it_lob_21_lob_09_not_during_a_game() -> void:
	await _table.open(5)
	var before := _looks()
	await _table.start_game([Roles.CHEF, Roles.EMPATH, Roles.MONK, Roles.POISONER, Roles.IMP])
	var data := {"look": _free_look()}
	assert_eq(await _table.send(1, RequestKinds.SET_LOOK, data), RefuseReasons.NOT_NOW)
	assert_eq(_looks(), before)


func test_it_lob_22_net_08_new_host_keeps_the_characters() -> void:
	await _table.open(3)
	var wanted := _free_look()
	await _table.send(2, RequestKinds.SET_LOOK, {"look": wanted})
	var before := _looks()
	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(1, [2, 3])
	assert_eq([_look(1), _look(2), _look(3)], before.slice(1))
	assert_eq(_look(2), wanted)
	_assert_same_for_everyone()


func test_it_lob_22_net_11_returning_mid_game_keeps_the_character() -> void:
	await _table.open(5)
	await _table.start_game([Roles.CHEF, Roles.EMPATH, Roles.MONK, Roles.POISONER, Roles.IMP])
	var before := _looks()
	await _table.drop(2)
	await _table.bring_back(2)
	assert_eq(_looks(), before)
	_assert_same_for_everyone()


func test_it_lob_26_lob_09_every_character_is_complete() -> void:
	var seen := {}
	for look in Looks.ALL:
		assert_false(seen.has(look), "%s is listed once" % look)
		seen[look] = true
		assert_eq(Looks.portrait(look).get_height(), 38, look)
		assert_eq(Looks.sheet(look, "Idle").get_size(), Vector2(64, 16), look)
		assert_eq(Looks.sheet(look, "Walk").get_size(), Vector2(64, 64), look)
	assert_gte(Looks.ALL.size(), RoomLimits.PLAYERS + 1 + RoomLimits.SPECTATORS)


func test_it_lob_39_lob_09_everyone_gets_a_different_character() -> void:
	var room := Room.new()
	for i in RoomLimits.PLAYERS + 1 + RoomLimits.SPECTATORS:
		room.join(Member.new(StringName("m%d" % i), "P"))
	var looks := {}
	for member in room.members:
		assert_has(Looks.ALL, member.look)
		looks[member.look] = true
	assert_eq(looks.size(), room.members.size())

	# Whoever leaves gives theirs back
	var free := room.members[5].look
	room.leave(room.members[5])
	assert_has(Looks.not_taken(room.members), free)
	assert_does_not_have(Looks.not_taken(room.members), room.members[1].look)


## The character of whoever is on [param side], as the host has it.
func _look(side: int) -> StringName:
	return _table.host_room().member_by_id(_table.id(side)).look


func _looks() -> Array:
	return range(_table.sides.size()).map(_look)


func _free_look() -> StringName:
	var taken := _table.host_room().members.map(func(m: Member) -> StringName: return m.look)
	for look in Looks.ALL:
		if not taken.has(look):
			return look
	return &""


func _assert_same_for_everyone() -> void:
	var expected := _table.host_room().members.map(func(m: Member) -> StringName: return m.look)
	for side in _table.sides:
		if side.my_id != &"":
			assert_eq(side.room.members.map(func(m: Member) -> StringName: return m.look), expected)
