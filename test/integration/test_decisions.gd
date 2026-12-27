extends GutTest
## IT-ASK: the game waits for the Storyteller's answers (ST-11, ST-12). Side 0 is the host and the
## Storyteller. Unless a test says otherwise, the players are 1 Imp, 2 Poisoner, 3 Monk,
## 4 Undertaker, 5 Slayer, 6 Virgin and 7 Empath.

const HOST := OnlineTable.HOST
const IMP := 1
const POISONER := 2
const MONK := 3
const VIRGIN := 6
const EMPATH := 7
const ROLE_IDS := [
	Roles.IMP,
	Roles.POISONER,
	Roles.MONK,
	Roles.UNDERTAKER,
	Roles.SLAYER,
	Roles.VIRGIN,
	Roles.EMPATH
]

const OK := RefuseReasons.NONE
const NOT_NOW := RefuseReasons.NOT_NOW
const BAD_REQUEST := RefuseReasons.BAD_REQUEST

var _table: OnlineTable


func before_each() -> void:
	_table = add_child_autofree(OnlineTable.new())


func after_each() -> void:
	await _table.close()


func _start(role_ids := ROLE_IDS, agrees := true) -> void:
	await _table.open(role_ids.size())
	await _table.start_game(role_ids, agrees)


func _question() -> Dictionary:
	return _table.view(HOST).question()


func _told(side: int) -> Array:
	return (
		_table
		. view(side)
		. log_entries
		. filter(func(e: LogEntry) -> bool: return e.kind == LogKinds.TOLD)
		. map(func(e: LogEntry) -> Dictionary: return e.data["info"])
	)


## Wakes [param side], and everyone before them. Whoever has to pick someone is skipped, unless
## [param picks] has their target, by side.
func _wake(side: int, picks := {}) -> void:
	while _table.view(HOST).awake().get("player") != _table.id(side):
		await _table.send(HOST, RequestKinds.WAKE_NEXT)
		if _table.view(HOST).awake().is_empty():
			fail_test("side %d never woke" % side)
			return
		for picker: int in picks:
			if _table.view(HOST).awake()["player"] == _table.id(picker):
				var data := {"targets": [_table.id(picks[picker])]}
				await _table.act(picker, RequestKinds.PICK, data)


func _ask_to_give_info() -> void:
	assert_eq(await _table.send(HOST, RequestKinds.GIVE_INFO), OK)


## What kind of messages [param side] got, without what they say.
func _shape(side: int) -> Array:
	return _table.seen[side].map(
		func(message: Dictionary) -> Array:
			var kinds: Array = message["log"].map(
				func(e: Dictionary) -> StringName: return e["kind"]
			)
			return [message["state"].keys(), kinds]
	)


func test_it_ask_01_st_11_true_info_is_confirmed_too() -> void:
	await _start()
	await _wake(EMPATH)
	var before := _table.seen.map(func(messages: Array) -> int: return messages.size())
	await _ask_to_give_info()

	assert_eq(_question()["info"]["count"], 1, "next to the Imp")
	assert_eq(_question()["info"]["receiver"], _table.id(EMPATH))
	assert_false(_question()["may_be_false"])
	for side in range(IMP, EMPATH + 1):
		assert_eq(_table.seen[side].size(), before[side], "nobody else was sent anything")
		assert_eq(_table.view(side).question(), {})
	assert_false(_table.view(HOST).awake().is_empty(), "nothing has happened yet")

	assert_eq(await _table.confirm(), OK)
	assert_eq(_told(EMPATH)[0]["count"], 1)
	assert_eq(_question(), {})
	assert_eq(_table.view(HOST).awake(), {})


func test_it_ask_02_st_11_rule_61_poisoned_and_drunk() -> void:
	await _start()
	await _wake(EMPATH, {POISONER: EMPATH})
	await _ask_to_give_info()
	assert_eq(_question()["info"]["count"], 1, "starts from the truth")
	assert_true(_question()["may_be_false"])
	assert_eq(await _table.confirm(0), OK)
	assert_eq(_told(EMPATH)[0]["count"], 0)


func test_it_ask_02_st_11_rule_61_the_drunk() -> void:
	const DRUNK := 2
	await _start(
		[Roles.IMP, Roles.DRUNK, Roles.MONK, Roles.SLAYER, Roles.VIRGIN, Roles.POISONER], false
	)
	assert_eq(_question()["reason"], ChoiceReasons.DRUNK_FAKE_ROLE)
	assert_eq(await _table.confirm(Roles.EMPATH), OK)
	await _wake(DRUNK)
	await _ask_to_give_info()
	assert_eq(_question()["info"]["count"], 1)
	assert_true(_question()["may_be_false"])
	assert_eq(await _table.confirm(2), OK)
	assert_eq(_told(DRUNK)[0]["count"], 2)


func test_it_ask_03_st_11_healthy_players_are_never_lied_to() -> void:
	await _start()
	await _wake(EMPATH)
	await _ask_to_give_info()
	var question := _question()
	assert_eq(await _table.confirm(0), BAD_REQUEST)
	assert_eq(_told(EMPATH), [])
	assert_eq(_question(), question, "still the same question")
	assert_eq(await _table.confirm(1), OK)
	assert_eq(_told(EMPATH)[0]["count"], 1)


func test_it_ask_04_st_11_nothing_shows_that_someone_is_poisoned() -> void:
	var shapes := []
	for target: int in [MONK, EMPATH]:
		await _start()
		_table.seen[EMPATH].clear()
		await _wake(EMPATH, {POISONER: target})
		await _ask_to_give_info()
		await _table.confirm()
		shapes.append(_shape(EMPATH))
		await _table.close()
		_table = add_child_autofree(OnlineTable.new())
	assert_gt(shapes[0].size(), 0)
	assert_eq(shapes[0], shapes[1])


func test_it_ask_07_rule_63_spy_nominates_the_virgin() -> void:
	const SPY := 2
	var role_ids := ROLE_IDS.duplicate()
	role_ids[SPY - 1] = Roles.SPY
	await _start(role_ids)
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.send(SPY, RequestKinds.NOMINATE, {"target": _table.id(VIRGIN)})
	assert_eq(_question()["reason"], ChoiceReasons.SPY_MISREGISTER)
	assert_eq(_question()["about"], _table.id(SPY))
	assert_eq(_question()["viewer"], _table.id(VIRGIN))
	assert_eq(_question()["looking_for"], &"TEAM_TOWNSFOLK")
	assert_eq(_question()["default"], Roles.SPY)
	assert_true(_table.player(SPY).alive)
	assert_almost_eq(_table.view(MONK).time_left(), 60.0, 5.0, "not the vote's timer yet")

	await _table.confirm(Roles.CHEF)
	assert_false(_table.player(SPY).alive, "executed as a Townsfolk")
	await _table.send(HOST, RequestKinds.UNDO)
	await _table.send(SPY, RequestKinds.NOMINATE, {"target": _table.id(VIRGIN)})
	await _table.confirm()
	assert_true(_table.player(SPY).alive)
	assert_eq(_table.view(MONK).phase(), Phases.VOTING)


func test_it_ask_08_st_11_rule_63_chef_next_to_a_recluse() -> void:
	const RECLUSE := 2
	const MINION := 3
	const CHEF := 4
	await _start([Roles.IMP, Roles.RECLUSE, Roles.POISONER, Roles.CHEF, Roles.MONK, Roles.SLAYER])
	await _wake(CHEF)
	await _ask_to_give_info()
	assert_eq([_question()["about"], _question()["beside"]], [_table.id(RECLUSE), _table.id(IMP)])
	await _table.confirm(Roles.IMP)
	assert_eq(
		[_question()["about"], _question()["beside"]], [_table.id(RECLUSE), _table.id(MINION)]
	)
	assert_eq(_question()["viewer"], _table.id(CHEF))
	await _table.confirm(Roles.RECLUSE)

	assert_eq(_question()["info"]["count"], 1, "evil next to the Imp only")
	assert_eq(_told(CHEF), [])
	await _table.confirm()
	assert_eq(_told(CHEF)[0]["count"], 1)


func test_it_ask_09_st_11_choices_before_the_first_night() -> void:
	const DRUNK := 4
	const FORTUNE_TELLER := 5
	var role_ids := [
		Roles.IMP,
		Roles.POISONER,
		Roles.MONK,
		Roles.DRUNK,
		Roles.FORTUNE_TELLER,
		Roles.SLAYER,
		Roles.VIRGIN,
		Roles.UNDERTAKER
	]
	await _start(role_ids, false)

	assert_eq(_question()["reason"], ChoiceReasons.DRUNK_FAKE_ROLE)
	assert_eq(_question()["about"], _table.id(DRUNK))
	assert_eq(_table.view(DRUNK).phase(), Phases.SETUP)
	assert_eq(_table.view(DRUNK).role_id(), &"", "no role cards yet")
	assert_false(_question()["options"].has(Roles.MONK), "someone has that role")
	await _table.confirm(Roles.CHEF)

	assert_eq(_question()["reason"], ChoiceReasons.RED_HERRING)
	assert_eq(_question()["about"], _table.id(FORTUNE_TELLER))
	assert_eq(await _table.confirm(_table.id(IMP)), BAD_REQUEST, "only good players")
	await _table.confirm(_table.id(MONK))

	assert_eq(_question()["info"]["receiver"], _table.id(IMP))
	assert_eq(_told(IMP), [])
	await _table.confirm([Roles.SAINT, Roles.MAYOR, Roles.EMPATH])

	assert_eq(_question(), {})
	assert_eq(_table.view(DRUNK).role_id(), Roles.CHEF)
	assert_true(_table.player(MONK).has_status(Statuses.RED_HERRING))
	assert_eq(_told(IMP)[0]["bluffs"], [Roles.SAINT, Roles.MAYOR, Roles.EMPATH])
	assert_almost_eq(_table.view(DRUNK).time_left(), 300.0, 5.0, "the night's timer runs")
	assert_false(var_to_str(_table.seen[DRUNK]).contains(Roles.DRUNK))


func test_it_ask_11_st_12_players_cannot_answer() -> void:
	await _start()
	await _wake(EMPATH)
	await _ask_to_give_info()
	var data := {"question": _question()["number"]}
	for side: int in [EMPATH, IMP]:
		var reason := await _table.send(side, RequestKinds.CONFIRM, data)
		assert_eq(reason, RefuseReasons.NOT_ALLOWED)
	assert_eq(_told(EMPATH), [])


func test_it_ask_12_st_12_answers_that_make_no_sense() -> void:
	await _start()
	assert_eq(await _table.send(HOST, RequestKinds.CONFIRM, {"question": 1}), NOT_NOW)

	await _wake(EMPATH, {POISONER: EMPATH})
	await _ask_to_give_info()
	for answer: Variant in [3, -1, 1.0, "1", [1], {}, true]:
		assert_eq(await _table.confirm(answer), BAD_REQUEST, str(answer))
	for number: Variant in [null, "1", 1.5]:
		var data := {"question": number}
		assert_eq(await _table.send(HOST, RequestKinds.CONFIRM, data), BAD_REQUEST, str(number))
	assert_eq(_told(EMPATH), [])
	assert_eq(await _table.confirm(), OK)


func test_it_ask_15_st_12_net_13_storyteller_returns() -> void:
	const TELLER := 6
	var service := FakeService.new()
	_table.new_transport = service.transport
	await _table.open(6)
	await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(TELLER)})
	await _table.send(HOST, RequestKinds.LEAVE_SEAT)
	await _table.start_game([Roles.IMP, Roles.POISONER, Roles.MONK, Roles.EMPATH, Roles.SLAYER])
	while _table.view(TELLER).awake().get("player") != _table.id(4):
		await _table.send(TELLER, RequestKinds.WAKE_NEXT)
	await _table.send(TELLER, RequestKinds.GIVE_INFO)
	var question := _table.view(TELLER).question()
	assert_false(question.is_empty())

	await _table.drop(TELLER)
	await _table.bring_back(TELLER)
	assert_eq(_table.view(TELLER).question(), question)
	assert_eq(await _table.confirm(), OK)
	assert_eq(_told(4).size(), 1)


func test_it_ask_25_st_12_confirming_twice_answers_once() -> void:
	const RECLUSE := 2
	await _start([Roles.IMP, Roles.RECLUSE, Roles.POISONER, Roles.CHEF, Roles.MONK, Roles.SLAYER])
	await _wake(4)
	await _ask_to_give_info()
	var data := {"question": _question()["number"]}
	assert_eq(await _table.send(HOST, RequestKinds.CONFIRM, data), OK)
	assert_eq(await _table.send(HOST, RequestKinds.CONFIRM, data), NOT_NOW)
	assert_eq(_question()["about"], _table.id(RECLUSE), "the second question is still open")


func test_it_ask_26_st_12_st_13_undo_goes_back_one_question() -> void:
	await _start([Roles.IMP, Roles.RECLUSE, Roles.POISONER, Roles.CHEF, Roles.MONK, Roles.SLAYER])
	await _wake(4)
	await _ask_to_give_info()
	var first := _question()
	await _table.confirm(Roles.IMP)
	await _table.send(HOST, RequestKinds.UNDO)
	assert_eq(_question()["beside"], first["beside"])

	# Then the whole action, which never happened, so there's nothing to write down
	await _table.send(HOST, RequestKinds.UNDO)
	assert_eq(_question(), {})
	assert_eq(_table.view(HOST).awake()["player"], _table.id(4))
	assert_eq(_table.view(HOST).undo()["kind"], RequestKinds.WAKE_NEXT)
	var kinds := _table.view(HOST).log_entries.map(func(e: LogEntry) -> StringName: return e.kind)
	assert_false(kinds.has(LogKinds.UNDONE))


func test_it_ask_27_st_12_net_07_nothing_else_happens_meanwhile() -> void:
	await _start()
	await _wake(EMPATH)
	await _ask_to_give_info()
	assert_eq(await _table.send(HOST, RequestKinds.NEXT_PHASE), RefuseReasons.WAITING)
	assert_eq(await _table.send(HOST, RequestKinds.WAKE_NEXT), RefuseReasons.WAITING)
	var data := {"targets": [_table.id(IMP)]}
	var reason := await _table.send(MONK, RequestKinds.PICK, data)
	assert_eq(reason, NOT_NOW, "the same as always while asleep")
	assert_eq(GameManager.phase, Phases.FIRST_NIGHT)
	assert_eq(await _table.confirm(), OK)


func test_it_ask_28_st_12_rule_40_someone_leaves_meanwhile() -> void:
	await _start()
	await _wake(EMPATH)
	await _ask_to_give_info()
	assert_eq(_question()["info"]["among"], [_table.id(VIRGIN), _table.id(IMP)])

	var id := _table.id(VIRGIN)
	_table.sides[VIRGIN].leave_room()
	await _table.until(func() -> bool: return GameManager.player_by_id(id).departed)
	await _table.settle()
	assert_eq(_question()["info"]["among"], [_table.id(5), _table.id(IMP)], "asked again")
	assert_eq(await _table.confirm(), OK)
	assert_true(GameManager.player_by_id(id).departed)
	assert_eq(_told(EMPATH)[0]["among"], [_table.id(5), _table.id(IMP)])


func test_it_ask_29_st_12_whoever_is_told_leaves() -> void:
	await _start()
	await _wake(EMPATH)
	await _ask_to_give_info()
	var id := _table.id(EMPATH)
	_table.sides[EMPATH].leave_room()
	await _table.until(func() -> bool: return GameManager.player_by_id(id).departed)
	await _table.settle()
	assert_eq(_question(), {}, "nobody to tell")
	assert_eq(await _table.send(HOST, RequestKinds.NEXT_PHASE), OK, "the game goes on")
