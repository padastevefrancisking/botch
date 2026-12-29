# gdlint:disable=max-public-methods
extends GutTest
## IT-VIEW: what the host sends each person (NET-07). Side 0 is the host and the Storyteller. Unless
## a test says otherwise, the players are 1 Imp, 2 Poisoner, 3 Monk, 4 Undertaker, 5 Slayer,
## 6 Ravenkeeper and 7 Empath.

const HOST := OnlineTable.HOST
const IMP := 1
const POISONER := 2
const MONK := 3
const UNDERTAKER := 4
const SLAYER := 5
const RAVENKEEPER := 6
const EMPATH := 7
const ROLE_IDS := [
	Roles.IMP,
	Roles.POISONER,
	Roles.MONK,
	Roles.UNDERTAKER,
	Roles.SLAYER,
	Roles.RAVENKEEPER,
	Roles.EMPATH
]

var _table: OnlineTable


func before_each() -> void:
	_table = add_child_autofree(OnlineTable.new())


func after_each() -> void:
	await _table.close()


func _start(role_ids := ROLE_IDS) -> void:
	await _table.open(role_ids.size())
	await _table.start_game(role_ids)


## The log entries of [param kind] that [param side] can read now.
func _log(side: int, kind: StringName) -> Array:
	return _table.view(side).log_entries.filter(func(e: LogEntry) -> bool: return e.kind == kind)


func _told(side: int) -> Array:
	return _log(side, LogKinds.TOLD).map(func(e: LogEntry) -> Dictionary: return e.data["info"])


func _is_alive(viewer: int, side: int) -> bool:
	return _table.view(viewer).player(_table.id(side))["alive"]


## Checks everything [param side] was ever sent: no role but the one they believe in, no status,
## and nothing secret that isn't their own.
func _assert_no_secrets(side: int) -> void:
	var id := _table.id(side)
	assert_gt(_table.seen[side].size(), 0)
	for message: Dictionary in _table.seen[side]:
		var state: Dictionary = message["state"].duplicate()
		var role: StringName = state.get("role", &"")
		state.erase("role")
		var text := var_to_str(state)
		for word: String in ["ROLE_", "STATUS_", "grimoire", "setup_roles"]:
			assert_false(text.contains(word), "side %d was sent %s" % [side, word])
		if state.has("awake"):
			assert_eq(state["awake"]["player"], id)

		for entry: Dictionary in message["log"]:
			if entry["is_public"]:
				assert_false(var_to_str(entry).contains("ROLE_"))
			elif entry["kind"] == LogKinds.TOLD:
				assert_eq(entry["data"]["info"]["receiver"], id)
			else:
				assert_eq([entry["kind"], entry["data"]["player"]], [LogKinds.PICKED, id])
		if side != HOST:
			# Role cards only come once the Storyteller is done preparing
			var is_preparing: bool = state["phase"] == Phases.SETUP
			assert_eq(role, &"" if is_preparing else _table.player(side).shown_role.id)


func test_it_view_01_net_07_full_game_leaks_nothing() -> void:
	await _start()
	await _table.play_night({POISONER: [EMPATH]})
	await _table.vote(MONK, EMPATH, [IMP, POISONER, MONK, SLAYER])
	await _table.next_phase(Phases.NIGHT)

	# The Undertaker learns about the Empath, and the Monk stops the Imp
	await _table.play_night({POISONER: [IMP], MONK: [SLAYER], IMP: [SLAYER]})
	assert_eq(_told(UNDERTAKER).size(), 1)
	await _table.vote(SLAYER, MONK, [SLAYER])
	await _table.next_phase(Phases.NIGHT)

	await _table.play_night(
		{POISONER: [SLAYER], MONK: [SLAYER], IMP: [RAVENKEEPER], RAVENKEEPER: [IMP]}
	)
	assert_eq(_told(RAVENKEEPER).size(), 1)
	await _table.next_phase(Phases.DAWN)
	await _table.act(SLAYER, RequestKinds.CLAIM, {"target": _table.id(IMP)})
	assert_eq(GameManager.winner, Winners.NONE)

	for side in range(1, 8):
		_assert_no_secrets(side)


func test_it_view_02_rule_08_drunk() -> void:
	await _start([Roles.IMP, Roles.POISONER, Roles.DRUNK, Roles.MONK, Roles.CHEF, Roles.SLAYER])
	var believed := _table.player(3).shown_role.id
	assert_ne(believed, Roles.DRUNK)
	assert_eq(_table.view(3).role_id(), believed)

	await _table.play_night({POISONER: [SLAYER], 3: [IMP, POISONER]})
	await _table.next_phase(Phases.DAWN)
	assert_false(var_to_str(_table.seen[3]).contains("DRUNK"))
	_assert_no_secrets(3)
	assert_eq(_table.view(HOST).grimoire()[2]["role_id"], Roles.DRUNK, "the Storyteller knows")


func test_it_view_03_rule_12_death_at_night() -> void:
	await _start()
	await _table.next_phase(Phases.NIGHT)
	await _table.play_night({POISONER: [EMPATH], MONK: [EMPATH], IMP: [SLAYER]})
	assert_false(_table.player(SLAYER).alive)
	for viewer: int in [IMP, MONK, SLAYER]:
		assert_true(_is_alive(viewer, SLAYER), "side %d can't tell yet" % viewer)
		assert_eq(_log(viewer, LogKinds.DIED).size(), 0)
	assert_false(_is_alive(HOST, SLAYER))

	await _table.next_phase(Phases.DAWN)
	assert_false(_is_alive(SLAYER, SLAYER))
	assert_eq(_log(SLAYER, LogKinds.NIGHT_DEATHS).back().data["players"], [_table.id(SLAYER)])
	assert_eq(_log(MONK, LogKinds.DIED).size(), 0, "nobody hears how")


func test_it_view_04_net_07_private_info() -> void:
	await _start()
	watch_signals(EventBus)
	await _table.play_night({POISONER: [MONK]})
	assert_signal_emit_count(EventBus, "info_received", 1)
	assert_eq(_told(EMPATH).size(), 1)
	assert_true(_told(HOST).has(_told(EMPATH)[0]))
	for side: int in [IMP, POISONER]:
		assert_eq(_told(side).size(), 1, "only about each other")
	for side: int in [MONK, UNDERTAKER, SLAYER, RAVENKEEPER]:
		assert_eq(_told(side), [])


func test_it_view_05_net_07_poisoned_info_looks_normal() -> void:
	await _start()
	await _table.play_night({POISONER: [EMPATH]})
	var poisoned: Dictionary = _told(EMPATH)[0]
	await _table.next_phase(Phases.NIGHT)
	await _table.play_night({POISONER: [MONK], MONK: [SLAYER], IMP: [MONK]})
	var healthy: Dictionary = _told(EMPATH)[1]
	assert_eq(poisoned.keys(), healthy.keys())
	_assert_no_secrets(EMPATH)


func test_it_view_06_rule_10_evil_learns_each_other() -> void:
	await _start()
	var to_monk: int = _table.seen[MONK].size()
	assert_eq(_told(IMP)[0]["minions"], [_table.id(POISONER)])
	assert_eq(_told(IMP)[0]["bluffs"].size(), 3)
	assert_eq(_told(POISONER)[0]["demon"], _table.id(IMP))
	assert_eq(_told(MONK), [])

	# The first night goes on, and someone asleep is sent nothing at all
	await _table.play_night({POISONER: [EMPATH]})
	assert_eq(_table.seen[MONK].size(), to_monk)


func test_it_view_07_net_07_spy() -> void:
	await _start([Roles.IMP, Roles.SPY, Roles.MONK, Roles.UNDERTAKER, Roles.SLAYER])
	await _table.play_night({})
	assert_eq(_told(2).size(), 1)
	assert_eq(_told(2)[0]["entries"].size(), 5)
	for side: int in [IMP, MONK, UNDERTAKER, SLAYER]:
		assert_eq(_told(side), [])
		_assert_no_secrets(side)


func test_it_view_08_net_07_failed_shots_and_saves_look_the_same() -> void:
	await _start()
	await _table.next_phase(Phases.NIGHT)

	# The Monk saves the Undertaker, and the Slayer is poisoned
	await _table.play_night({POISONER: [SLAYER], MONK: [UNDERTAKER], IMP: [UNDERTAKER]})
	await _table.next_phase(Phases.DAWN)
	assert_eq(_log(MONK, LogKinds.NIGHT_DEATHS).back().data["players"], [])
	assert_eq(_log(HOST, LogKinds.ATTACK_BLOCKED).size(), 1)

	# A poisoned Slayer's shot and a bluff, both at the Imp
	var before: int = _table.view(MONK).log_entries.size()
	for side: int in [SLAYER, EMPATH]:
		var state: Dictionary = _table.view(MONK)._state
		await _table.act(side, RequestKinds.CLAIM, {"target": _table.id(IMP)})
		assert_eq(_table.view(MONK)._state, state)
	var news := _table.view(MONK).log_entries.slice(before)
	assert_eq(
		news.map(func(e: LogEntry) -> StringName: return e.kind), [&"LOG_CLAIMED", &"LOG_CLAIMED"]
	)
	_assert_no_secrets(MONK)


func test_it_view_09_net_05_join_mid_game() -> void:
	await _start()
	await _table.play_night({POISONER: [EMPATH]})
	await _table.vote(MONK, SLAYER, [IMP, POISONER, MONK, EMPATH])
	var late: int = await _table.join("Late")

	var view := _table.view(late)
	assert_eq(view.role_id(), &"")
	assert_eq(view.on_block(), _table.id(SLAYER))
	assert_eq(view.phase(), Phases.NOMINATIONS)
	assert_true(view.has_timer())
	assert_gt(view.time_left(), 0.0)
	assert_eq(_log(late, LogKinds.VOTED).size(), 1)
	assert_true(view.log_entries.all(func(e: LogEntry) -> bool: return e.is_public))


func test_it_view_10_st_10_everyone_reads_the_full_log_at_the_end() -> void:
	await _start()
	await _table.play_night({POISONER: [EMPATH]})
	var late: int = await _table.join("Late")

	# Public entries after secret ones, so the full log isn't just theirs with more at the end
	await _table.next_phase(Phases.DAWN)
	watch_signals(EventBus)
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.GOOD})
	await _table.send(HOST, RequestKinds.REVEAL_ROLES)

	var expected := GameManager.game_log.entries.map(
		func(e: LogEntry) -> Dictionary: return e.to_view()
	)
	for side: int in [HOST, MONK, late]:
		var entries := _table.view(side).log_entries
		assert_eq(entries.map(func(e: LogEntry) -> Dictionary: return e.to_view()), expected)
		assert_eq(_table.view(side).winner(), Winners.GOOD)
		assert_eq(_table.view(side).grimoire().size(), 7)
	assert_signal_not_emitted(EventBus, "info_received", "old info isn't news")


func test_it_view_11_rule_12_game_ends_at_night() -> void:
	await _start([Roles.IMP, Roles.POISONER, Roles.MONK, Roles.UNDERTAKER, Roles.SLAYER])
	await _table.vote(IMP, UNDERTAKER, [IMP, POISONER, MONK])
	await _table.next_phase(Phases.NIGHT)
	await _table.play_night({POISONER: [MONK], MONK: [SLAYER], IMP: [SLAYER]})
	await _table.next_phase(Phases.NIGHT)
	await _table.vote(IMP, SLAYER, [])
	await _table.next_phase(Phases.NIGHT)
	await _table.play_night({POISONER: [MONK], MONK: [POISONER], IMP: [MONK]})
	assert_eq(_table.view(MONK).winner(), Winners.EVIL)
	assert_false(_is_alive(POISONER, MONK))


func test_it_view_12_net_07_host_who_plays() -> void:
	# Side 5 tells the story, and the host takes the Imp's place
	await _table.open(5)
	await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(5)})
	var role_ids := [Roles.IMP, Roles.POISONER, Roles.MONK, Roles.UNDERTAKER, Roles.SLAYER]
	for side in role_ids.size():
		var data := {"member": _table.id(side), "role": role_ids[side]}
		await _table.send(5, RequestKinds.ASSIGN_ROLE, data)
	assert_eq(_table.view(5).setup_roles()[_table.id(HOST)], Roles.IMP)
	assert_eq(_table.view(HOST).setup_roles(), {})
	_table.seen[HOST].clear()

	await _table.send(5, RequestKinds.START_GAME)
	await _table.send(5, RequestKinds.WAKE_NEXT)
	await _table.act(1, RequestKinds.PICK, {"targets": [_table.id(2)]})
	assert_eq(_table.view(HOST).role_id(), Roles.IMP)
	assert_eq(_table.view(HOST).grimoire(), [])
	assert_eq(_table.view(5).grimoire().size(), 5)
	_assert_no_secrets(HOST)


func test_it_view_13_net_07_scarlet_woman_takes_over() -> void:
	await _start([Roles.IMP, Roles.SCARLET_WOMAN, Roles.MONK, Roles.UNDERTAKER, Roles.SLAYER])
	await _table.next_phase(Phases.DAWN)
	await _table.act(SLAYER, RequestKinds.CLAIM, {"target": _table.id(IMP)})
	assert_eq(_table.view(2).role_id(), Roles.IMP)
	assert_eq(_told(2).size(), 1)
	for side: int in [IMP, MONK, UNDERTAKER, SLAYER]:
		assert_eq(_told(side), [])
		_assert_no_secrets(side)


func test_it_view_14_net_07_only_the_awake_player_is_asked() -> void:
	await _start()
	await _table.send(HOST, RequestKinds.WAKE_NEXT)
	var awake := _table.view(POISONER).awake()
	assert_eq([awake["pick_count"], awake["targets"].size()], [1, 7])
	assert_eq(_table.view(HOST).awake(), awake)
	assert_eq(_table.view(IMP).awake(), {})

	await _table.next_phase(Phases.DAWN)
	assert_eq(_table.view(POISONER).awake(), {}, "the Storyteller ended the night")


func test_it_view_17_st_06_who_still_has_to_wake() -> void:
	await _start()
	var expected := NightOrder.wake_list(GameManager.players, true)
	assert_eq(_table.view(HOST).to_wake(), PlayerState.ids(expected))
	for i in expected.size():
		await _table.send(HOST, RequestKinds.WAKE_NEXT)
		assert_eq(_table.view(HOST).to_wake(), PlayerState.ids(expected.slice(i + 1)))
		for side in range(1, _table.sides.size()):
			assert_eq(_table.view(side).to_wake(), [], "only the Storyteller")

	await _table.next_phase(Phases.DAWN)
	assert_eq(_table.view(HOST).to_wake(), [])


func test_it_view_15_st_02_timer() -> void:
	await _start()
	await _table.next_phase(Phases.TALKS)
	assert_almost_eq(_table.view(MONK).time_left(), 300.0, 5.0)
	await _table.send(HOST, RequestKinds.CHANGE_TIMER, {"seconds": 60})
	assert_almost_eq(_table.view(MONK).time_left(), 360.0, 5.0)
	await _table.send(HOST, RequestKinds.PAUSE_TIMER, {"is_paused": true})
	var left := _table.view(MONK).time_left()
	OS.delay_msec(20)
	assert_eq(_table.view(MONK).time_left(), left, "it stands still for everyone")


func test_it_view_16_st_10_long_log_arrives_whole() -> void:
	await _start()
	for i in 100:
		EventBus.announced.emit(StringName("NEWS_%d" % i))
	await _table.send(HOST, RequestKinds.WAKE_NEXT)
	var heard := _log(MONK, LogKinds.ANNOUNCED)
	assert_eq(heard.size(), 100)
	assert_eq(heard.back().data["announcement"], &"NEWS_99")


func test_it_dusk_06_rule_16_nobody_is_on_the_block() -> void:
	# The Monk is on the block, but the Virgin's ability takes today's execution
	await _start([Roles.IMP, Roles.POISONER, Roles.MONK, Roles.VIRGIN, Roles.CHEF, Roles.SAINT])
	await _table.vote(1, MONK, [1, 2, 3, 4])
	assert_eq(_table.view(2).on_block(), _table.id(MONK))
	await _table.act(5, RequestKinds.NOMINATE, {"target": _table.id(4)})
	await _table.next_phase(Phases.DUSK)
	assert_eq(_table.view(2).on_block(), &"")
	assert_true(_is_alive(2, MONK))
	assert_false(_is_alive(2, 5))


func test_it_view_18_net_07_sleepers_are_not_sent_the_room_again() -> void:
	await _start()
	var messages := [0]
	_table.sides[MONK].room_changed.connect(func() -> void: messages[0] += 1)
	await _table.play_night({POISONER: [EMPATH]})
	assert_eq(messages[0], 0, "nothing in the room changed")

	# But every real change arrives
	await _table.drop(SLAYER)
	assert_eq(messages[0], 1)
	for seconds: float in [60.0, 90.0]:
		var data := {"phase": Phases.TALKS, "seconds": seconds}
		await _table.send(HOST, RequestKinds.SET_PHASE_SECONDS, data)
		assert_eq(_table.sides[MONK].room.phase_seconds[Phases.TALKS], seconds)
	assert_eq(messages[0], 3)


func test_it_view_19_rule_08_the_game_ends_before_the_first_night() -> void:
	const DRUNK := 3
	var role_ids := [Roles.IMP, Roles.POISONER, Roles.DRUNK, Roles.MONK, Roles.CHEF, Roles.SLAYER]
	await _table.open(role_ids.size())
	await _table.start_game(role_ids, false)
	assert_false(_table.view(HOST).question().is_empty(), "which role the Drunk believes in")
	_table.sides[IMP].leave_room()
	await _table.until(func() -> bool: return GameManager.winner != Winners.NONE)
	await _table.settle()

	assert_eq(_table.view(DRUNK).winner(), Winners.GOOD)
	assert_eq(_table.view(DRUNK).role_id(), &"")
	assert_false(var_to_str(_table.seen[DRUNK]).contains("DRUNK"))
	assert_eq(_table.view(HOST).question(), {}, "there is nothing left to allow")
	assert_eq(await _table.send(HOST, RequestKinds.REVEAL_ROLES), RefuseReasons.NONE)


func test_it_view_20_rule_26_nobody_is_on_the_block_after_the_virgin() -> void:
	await _start([Roles.IMP, Roles.POISONER, Roles.MONK, Roles.VIRGIN, Roles.CHEF, Roles.SAINT])
	await _table.vote(1, MONK, [1, 2, 3, 4])
	await _table.act(5, RequestKinds.NOMINATE, {"target": _table.id(4)})
	assert_eq(_table.view(2).phase(), Phases.NOMINATIONS)
	assert_eq(_table.view(2).day()["will_be_executed"], &"")
	assert_eq(_table.view(2).on_block(), &"", "today's execution is already used")


func test_it_view_21_net_11_an_empty_log_is_sent_too() -> void:
	# Whoever returns may still have the log of the game before this one
	var role_ids := [Roles.IMP, Roles.POISONER, Roles.DRUNK, Roles.MONK, Roles.CHEF, Roles.SLAYER]
	await _table.open(role_ids.size())
	await _table.start_game(role_ids, false)
	assert_eq(GameManager.game_log.entries.size(), 0, "still preparing")

	var host := _table.sides[HOST]
	var member := host.room.member_by_id(_table.id(MONK))
	host._views.forget(member)
	var has_log := func(news: Dictionary) -> bool: return news.has("log")
	assert_true(host._views.news_for(member).any(has_log))
	assert_false(host._views.news_for(member).any(has_log), "only once")


func test_it_view_22_rule_40_the_hand_of_someone_who_left() -> void:
	await _start()
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.act(MONK, RequestKinds.NOMINATE, {"target": _table.id(IMP)})
	for side: int in [MONK, SLAYER]:
		await _table.send(side, RequestKinds.RAISE_HAND)

	# Whoever only dropped may still return, so their hand stays up
	var slayer := {"member": _table.id(SLAYER)}
	await _table.drop(SLAYER)
	assert_eq(_table.view(EMPATH).vote()["hands"], [_table.id(MONK), slayer["member"]])
	await _table.send(HOST, RequestKinds.MARK_GONE, slayer)
	assert_eq(_table.view(EMPATH).vote()["hands"], [_table.id(MONK)])

	await _table.send(HOST, RequestKinds.NEXT_PHASE)
	assert_eq(_log(EMPATH, LogKinds.VOTED)[0].data["count"], 1, "as many as everyone saw")
