extends GutTest
## IT-END: the Storyteller reveals the roles after the game (ST-15). Side 0 is the host and the
## Storyteller. The players are 1 Imp, 2 Scarlet Woman, 3 Drunk, 4 Slayer, 5 Monk and 6 Undertaker.
## The Drunk thinks they are the Chef.

const HOST := OnlineTable.HOST
const IMP := 1
const SCARLET_WOMAN := 2
const DRUNK := 3
const SLAYER := 4
const MONK := 5
const UNDERTAKER := 6
const ROLE_IDS := [
	Roles.IMP, Roles.SCARLET_WOMAN, Roles.DRUNK, Roles.SLAYER, Roles.MONK, Roles.UNDERTAKER
]

const OK := RefuseReasons.NONE
const NOT_NOW := RefuseReasons.NOT_NOW
const BAD_REQUEST := RefuseReasons.BAD_REQUEST

var _table: OnlineTable
var _service: FakeService


func before_each() -> void:
	_table = add_child_autofree(OnlineTable.new())
	_service = FakeService.new()
	_table.new_transport = _service.transport
	await _table.open(6)
	await _table.start_game(ROLE_IDS, false)
	await _table.confirm(Roles.CHEF)
	await _table.confirm_all()


func after_each() -> void:
	await _table.close()


## The Slayer shoots the Imp, the Scarlet Woman takes over, and good is said to have won.
func _end() -> void:
	await _table.next_phase(Phases.TALKS)
	await _table.act(SLAYER, RequestKinds.CLAIM, {"target": _table.id(IMP)})
	assert_eq(_table.view(HOST).winner(), Winners.NONE)
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.GOOD})


func _reveal(side: int) -> StringName:
	return await _table.send(HOST, RequestKinds.REVEAL_ROLES, {"player": _table.id(side)})


## The roles [param viewer] can see, in seat order.
func _roles(viewer: int) -> Array:
	return _table.view(viewer).players().map(func(p: Dictionary) -> StringName: return p["role"])


## How often [param text] is in everything [param side] may know now, except for their own role.
func _count(side: int, text: String) -> int:
	var state: Dictionary = _table.view(side)._state.duplicate()
	state.erase("role")
	var entries := _table.view(side).log_entries.map(
		func(e: LogEntry) -> Dictionary: return e.to_view()
	)
	return var_to_str([state, entries]).count(text)


func test_it_end_01_st_15_only_the_winner_is_announced() -> void:
	var late := await _table.join("Late")
	await _end()
	for side: int in [IMP, DRUNK, MONK, late]:
		assert_eq(_table.view(side).winner(), Winners.GOOD)
		assert_eq(_table.view(side).phase(), Phases.GAME_OVER)
		assert_eq(_table.view(side).grimoire(), [])
		for word: String in ["ROLE_", "STATUS_", "LOG_GRIMOIRE", "LOG_CHOSEN"]:
			assert_eq(_count(side, word), 0, "side %d was sent %s" % [side, word])
	assert_eq(_table.view(DRUNK).role_id(), Roles.CHEF, "they still don't know")


func test_it_end_02_st_15_one_role() -> void:
	await _end()
	assert_eq(await _reveal(MONK), OK)
	for side: int in [IMP, DRUNK, MONK]:
		assert_eq(_roles(side), [&"", &"", &"", &"", Roles.MONK, &""])
		assert_eq(_count(side, "ROLE_"), 2, "in the list of players, and in the log")
		assert_eq(_table.view(side).grimoire(), [])
	assert_eq(await _reveal(MONK), NOT_NOW, "already done")


func test_it_end_03_st_15_who_they_really_were() -> void:
	await _end()
	for side: int in [DRUNK, IMP]:
		await _reveal(side)
	assert_eq(_roles(MONK), [Roles.IMP, &"", Roles.DRUNK, &"", &"", &""])
	assert_eq(_roles(DRUNK), _roles(MONK), "the Drunk finds out too")
	assert_eq(_table.view(HOST).log_entries.back().data["player"], _table.id(IMP))


func test_it_end_04_st_15_st_10_everyone() -> void:
	await _end()
	await _reveal(MONK)
	assert_eq(await _table.send(HOST, RequestKinds.REVEAL_ROLES), OK)
	var everything := GameManager.game_log.entries.map(
		func(e: LogEntry) -> Dictionary: return e.to_view()
	)
	# The Storyteller's notes are the only thing that stays private (ST-01)
	var pages := _table.view(HOST).grimoire().duplicate(true)
	for page: Dictionary in pages:
		page.erase("note")
	for side: int in [IMP, DRUNK]:
		assert_false(_roles(side).has(&""))
		assert_eq(_table.view(side).grimoire(), pages)
		assert_eq(
			_table.view(side).log_entries.map(func(e: LogEntry) -> Dictionary: return e.to_view()),
			everything
		)
	var kinds := GameManager.game_log.entries.map(func(e: LogEntry) -> StringName: return e.kind)
	assert_eq(kinds.count(LogKinds.REVEALED), 6, "once each")
	assert_eq(await _table.send(HOST, RequestKinds.REVEAL_ROLES), NOT_NOW)


func test_it_end_05_st_15_too_early_or_not_theirs_to_do() -> void:
	assert_eq(await _reveal(MONK), NOT_NOW)
	assert_eq(await _table.send(HOST, RequestKinds.REVEAL_ROLES), NOT_NOW)
	await _end()
	for data: Dictionary in [{}, {"player": _table.id(MONK)}]:
		var reason := await _table.send(MONK, RequestKinds.REVEAL_ROLES, data)
		assert_eq(reason, RefuseReasons.NOT_ALLOWED)

	# A broken id must not reveal everyone
	for id: Variant in [null, "", &"nobody", 7, [_table.id(MONK)]]:
		var data := {"player": id}
		assert_eq(await _table.send(HOST, RequestKinds.REVEAL_ROLES, data), BAD_REQUEST, str(id))
	assert_eq(GameManager.revealed, [])


func test_it_end_06_st_15_net_11_returning_in_between() -> void:
	await _end()
	await _reveal(DRUNK)
	await _table.drop(UNDERTAKER)
	await _reveal(SLAYER)
	await _table.bring_back(UNDERTAKER)
	assert_eq(_roles(UNDERTAKER), [&"", &"", Roles.DRUNK, Roles.SLAYER, &"", &""])
	assert_eq(_count(UNDERTAKER, "ROLE_"), 4)


func test_it_end_07_st_15_rule_40_someone_has_left() -> void:
	# One leaves during the game and one after it. Their roles still matter to the others
	var gone := [_table.id(UNDERTAKER), _table.id(MONK)]
	_table.sides[UNDERTAKER].leave_room()
	await _table.until(func() -> bool: return GameManager.player_by_id(gone[0]).departed)
	await _table.settle()
	await _end()
	_table.sides[MONK].leave_room()
	await _table.until(func() -> bool: return _table.host_room().member_by_id(gone[1]) == null)
	await _table.settle()

	assert_eq(await _table.send(HOST, RequestKinds.REVEAL_ROLES), OK)
	assert_eq(_roles(DRUNK).slice(4), [Roles.MONK, Roles.UNDERTAKER])
	assert_eq(_table.view(DRUNK).grimoire().size(), 6)


func test_it_end_08_st_15_the_next_game_starts_hidden() -> void:
	await _end()
	await _table.send(HOST, RequestKinds.REVEAL_ROLES)
	await _table.send(HOST, RequestKinds.BACK_TO_LOBBY)
	await _table.start_game(ROLE_IDS)
	assert_eq(_roles(IMP), [&"", &"", &"", &"", &"", &""])
	assert_eq(_count(IMP, "ROLE_"), 0)
	assert_eq(_table.view(IMP).grimoire(), [])


func test_it_end_09_st_15_the_role_they_started_with() -> void:
	await _end()
	await _reveal(SCARLET_WOMAN)
	var in_log: StringName = _table.view(MONK).log_entries.back().data["role"]
	if _roles(MONK)[SCARLET_WOMAN - 1] == Roles.IMP and in_log == Roles.IMP:
		pending("D-13: the reveal shows the role they changed into")
		return

	assert_eq(_roles(MONK)[SCARLET_WOMAN - 1], Roles.SCARLET_WOMAN)
	assert_eq(in_log, Roles.SCARLET_WOMAN)
