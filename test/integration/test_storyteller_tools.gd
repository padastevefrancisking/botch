extends GutTest
## IT-TOOL: what the host does with the Storyteller's timer, notes and announcements. Side 0 is the
## host and the Storyteller, and the players are 1 Imp, 2 Poisoner, 3 Monk, 4 Undertaker, 5 Slayer.

const HOST := OnlineTable.HOST
const IMP := 1
const POISONER := 2
const MONK := 3
const SLAYER := 5
const ROLE_IDS := [Roles.IMP, Roles.POISONER, Roles.MONK, Roles.UNDERTAKER, Roles.SLAYER]
const SECRET := "claims to be the Chef"

const OK := RefuseReasons.NONE
const NOT_ALLOWED := RefuseReasons.NOT_ALLOWED
const NOT_NOW := RefuseReasons.NOT_NOW
const BAD_REQUEST := RefuseReasons.BAD_REQUEST

var _table: OnlineTable


func before_each() -> void:
	_table = add_child_autofree(OnlineTable.new())
	await _table.open(5)


func after_each() -> void:
	await _table.close()


func test_it_tool_01_st_05_less_and_more_time() -> void:
	await _table.start_game(ROLE_IDS)
	await _table.next_phase(Phases.TALKS)
	assert_eq(await _change_timer(-60), OK)
	assert_almost_eq(_table.view(MONK).time_left(), 240.0, 1.0)
	assert_eq(await _change_timer(30), OK)
	assert_almost_eq(_table.view(MONK).time_left(), 270.0, 1.0)

	# It never ends the phase by itself, and is never longer than a phase may be
	assert_eq(await _change_timer(-600), OK)
	assert_almost_eq(GameManager.timer.time_left, Phases.MIN_SECONDS, 0.5)
	GameManager.timer.start(2.0)
	assert_eq(await _change_timer(-10), OK)
	assert_lte(GameManager.timer.time_left, 2.0, "less time never means more")
	for i in 7:
		await _change_timer(600)
	assert_lte(GameManager.timer.time_left, Phases.MAX_SECONDS)

	# Paused, it stays paused
	await _table.send(HOST, RequestKinds.RESTART_TIMER)
	await _table.send(HOST, RequestKinds.PAUSE_TIMER, {"is_paused": true})
	await _change_timer(-100)
	assert_true(_table.view(MONK).is_timer_paused())
	assert_almost_eq(_table.view(MONK).time_left(), 200.0, 1.0)


func test_it_tool_01_st_05_after_time_ran_out() -> void:
	await _table.start_game(ROLE_IDS)
	await _table.next_phase(Phases.TALKS)
	GameManager.timer.start(0.01)
	await wait_for_signal(EventBus.time_up, 1.0)
	assert_eq(await _change_timer(-10), NOT_NOW)
	assert_true(GameManager.timer.is_stopped())
	assert_eq(await _change_timer(30), OK)
	assert_almost_eq(_table.view(MONK).time_left(), 30.0, 1.0)


func test_it_tool_02_st_05_nonsense_times() -> void:
	await _table.start_game(ROLE_IDS)
	await _table.next_phase(Phases.TALKS)
	var too_much := Requests.MAX_CHANGE_SECONDS + 1
	for seconds: Variant in [0, too_much, -too_much, NAN, INF, -INF, "10", null, true]:
		assert_eq(await _change_timer(seconds), BAD_REQUEST, str(seconds))
	assert_almost_eq(GameManager.timer.time_left, 300.0, 1.0)


func test_it_tool_03_st_01_net_07_notes_are_for_the_storyteller_only() -> void:
	await _table.start_game(ROLE_IDS)
	var late := await _table.join("Late")
	var log_size := _table.view(HOST).log_entries.size()
	assert_eq(await _write(MONK, "  %s\n" % SECRET), OK)
	assert_eq(_note(MONK), SECRET)
	assert_eq(_note(IMP), "")
	await _write(MONK, SECRET + "!")
	assert_eq(_note(MONK), SECRET + "!", "it can change")
	assert_eq(_table.view(HOST).log_entries.size(), log_size, "nor is it in the log")

	# Not even once everyone may see every role
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	await _table.send(HOST, RequestKinds.REVEAL_ROLES)
	assert_eq(_table.view(IMP).grimoire().size(), 5)
	for side in range(IMP, late + 1):
		assert_gt(_table.seen[side].size(), 0)
		assert_false(var_to_str(_table.seen[side]).contains(SECRET), "side %d" % side)
		assert_false(var_to_str(_table.sides[side].room.to_view()).contains(SECRET))

	await _write(MONK, " ")
	assert_eq(_note(MONK), "", "cleared")


func test_it_tool_03_net_04_nonsense_notes() -> void:
	await _table.start_game(ROLE_IDS)
	for data: Dictionary in [
		{},
		{"player": _table.id(MONK)},
		{"player": _table.id(MONK), "text": 5},
		{"player": &"nobody", "text": "x"},
		{"player": _table.id(HOST), "text": "x"},
		{"text": "x"},
	]:
		assert_eq(await _table.send(HOST, RequestKinds.SET_NOTE, data), BAD_REQUEST, str(data))
	await _write(MONK, "x".repeat(5000))
	assert_eq(_note(MONK).length(), RoomLimits.NOTE_LENGTH)
	var data := {"player": _table.id(MONK), "text": "y"}
	assert_eq(await _table.send(IMP, RequestKinds.SET_NOTE, data), NOT_ALLOWED)


func test_it_tool_04_st_13_notes_stay_after_an_undo() -> void:
	await _table.start_game(ROLE_IDS)
	await _table.next_phase(Phases.TALKS)
	await _write(MONK, SECRET)
	var before := _table.view(HOST).undo()
	await _table.act(SLAYER, RequestKinds.CLAIM, {"target": _table.id(MONK)})
	await _table.send(HOST, RequestKinds.UNDO)
	assert_eq(_note(MONK), SECRET)
	assert_eq(_table.view(HOST).undo(), before, "a note isn't a step")

	# The next game starts without them
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	await _table.send(HOST, RequestKinds.BACK_TO_LOBBY)
	await _table.start_game(ROLE_IDS)
	assert_eq(_note(MONK), "")


func test_it_tool_04_net_13_notes_when_the_storyteller_returns() -> void:
	# The Storyteller isn't the host this time
	await _table.join("Teller")
	await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(6)})
	await _table.send(6, RequestKinds.RANDOM_ROLES)
	await _table.send(6, RequestKinds.START_GAME)
	await _table.confirm_all()
	var data := {"player": _table.id(MONK), "text": SECRET}
	assert_eq(await _table.send(6, RequestKinds.SET_NOTE, data), OK)
	await _table.drop(6)
	await _table.bring_back(6)
	assert_eq(_note(MONK, 6), SECRET)
	assert_false(var_to_str(_table.seen[HOST]).contains(SECRET), "nor on the host's screen")


func test_it_tool_04_net_08_a_new_host_has_no_notes() -> void:
	var room := _table.host_room()
	room.notes[_table.id(MONK)] = SECRET
	room.take_over(room.member_by_id(_table.id(IMP)))
	assert_eq(room.notes, {} as Dictionary[StringName, String])


func test_it_tool_05_st_07_announcements() -> void:
	await _table.start_game(ROLE_IDS)
	var late := await _table.join("Late")
	await _table.next_phase(Phases.TALKS)
	await _table.act(SLAYER, RequestKinds.CLAIM, {"target": _table.id(MONK)})
	var before := _table.view(HOST).undo()
	assert_eq(await _announce(Announcements.COME_BACK), OK)
	for side in range(HOST, late + 1):
		assert_eq(_heard(side), [Announcements.COME_BACK])

	# Undo takes back the step before it, because everyone has already heard it
	assert_eq(_table.view(HOST).undo(), before)
	await _table.send(HOST, RequestKinds.UNDO)
	assert_eq(_heard(IMP), [Announcements.COME_BACK])
	assert_eq(_table.view(HOST).undo()["kind"], RequestKinds.NEXT_PHASE)


func test_it_tool_05_st_07_st_12_while_an_action_waits() -> void:
	await _table.start_game(ROLE_IDS)
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.send(MONK, RequestKinds.NOMINATE, {"target": _table.id(IMP)})
	assert_eq(await _announce(Announcements.QUIET), OK)
	assert_eq(_table.view(MONK).waiting()["kind"], RequestKinds.NOMINATE, "it still waits")
	await _table.confirm()
	assert_eq(_table.view(MONK).phase(), Phases.VOTING)
	assert_eq(_heard(IMP), [Announcements.QUIET])


func test_it_tool_05_st_07_before_the_first_night() -> void:
	var role_ids := ROLE_IDS.duplicate()
	role_ids[MONK - 1] = Roles.FORTUNE_TELLER
	await _table.start_game(role_ids, false)
	assert_eq(_table.view(HOST).phase(), Phases.SETUP)
	assert_eq(await _announce(Announcements.BREAK), OK)
	await _table.confirm_all()
	assert_eq(_table.view(IMP).phase(), Phases.FIRST_NIGHT)
	await _table.send(HOST, RequestKinds.UNDO)
	assert_false(_table.view(HOST).question().is_empty(), "the red herring again")
	await _table.confirm_all()
	assert_eq(_table.view(IMP).phase(), Phases.FIRST_NIGHT)
	assert_eq(_heard(IMP), [Announcements.BREAK])


func test_it_tool_05_net_04_nonsense_announcements() -> void:
	await _table.start_game(ROLE_IDS, false)
	for kind: Variant in ["Hello!", &"", null, 7]:
		assert_eq(await _announce(kind), BAD_REQUEST, str(kind))
	var data := {"announcement": Announcements.QUIET}
	assert_eq(await _table.send(IMP, RequestKinds.ANNOUNCE, data), NOT_ALLOWED)
	assert_eq(_heard(IMP), [])


func _change_timer(seconds: Variant) -> StringName:
	return await _table.send(HOST, RequestKinds.CHANGE_TIMER, {"seconds": seconds})


func _write(side: int, text: String) -> StringName:
	var data := {"player": _table.id(side), "text": text}
	return await _table.send(HOST, RequestKinds.SET_NOTE, data)


## What [param viewer] has written about [param side].
func _note(side: int, viewer := HOST) -> String:
	for page: Dictionary in _table.view(viewer).grimoire():
		if page["player"] == _table.id(side):
			return page["note"]
	return "no page"


func _announce(kind: Variant) -> StringName:
	return await _table.send(HOST, RequestKinds.ANNOUNCE, {"announcement": kind})


func _heard(side: int) -> Array:
	return (
		_table
		. view(side)
		. log_entries
		. filter(func(e: LogEntry) -> bool: return e.kind == LogKinds.ANNOUNCED)
		. map(func(e: LogEntry) -> StringName: return e.data["announcement"])
	)
