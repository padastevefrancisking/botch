# gdlint:disable=max-public-methods
extends GutTest
## IT-ASK: what players do waits until the Storyteller confirms it (ST-12), and the Storyteller can
## do it for them (ST-16). Side 0 is the host and the Storyteller. Unless a test says otherwise, the
## players are 1 Imp, 2 Poisoner, 3 Monk, 4 Undertaker, 5 Slayer, 6 Virgin and 7 Empath.

const HOST := OnlineTable.HOST
const IMP := 1
const POISONER := 2
const MONK := 3
const UNDERTAKER := 4
const SLAYER := 5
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
const NOT_ALLOWED := RefuseReasons.NOT_ALLOWED
const BAD_REQUEST := RefuseReasons.BAD_REQUEST
const WAITING := RefuseReasons.WAITING

var _table: OnlineTable


func before_each() -> void:
	_table = add_child_autofree(OnlineTable.new())


func after_each() -> void:
	await _table.close()


func _start(role_ids := ROLE_IDS) -> void:
	await _table.open(role_ids.size())
	await _table.start_game(role_ids)


func _start_over() -> void:
	await _table.close()
	_table = add_child_autofree(OnlineTable.new())


func _question() -> Dictionary:
	return _table.view(HOST).question()


## Wakes [param side]. Everyone before them is skipped.
func _wake(side: int) -> void:
	while _table.view(HOST).awake().get("player") != _table.id(side):
		assert_eq(await _table.send(HOST, RequestKinds.WAKE_NEXT), OK)
		if _table.view(HOST).awake().is_empty():
			fail_test("side %d never woke" % side)
			return


## The Storyteller does [param kind] for [param side].
func _do_for(side: int, kind: StringName, data := {}) -> StringName:
	data["player"] = _table.id(side)
	return await _table.send(HOST, kind, data)


func _at(side: int) -> Dictionary:
	return {"target": _table.id(side)}


func _picks(side: int) -> Dictionary:
	return {"targets": [_table.id(side)]}


func _waiting(kind: StringName, side: int, target: int) -> Dictionary:
	return {"kind": kind, "player": _table.id(side), "targets": [_table.id(target)]}


func _log(side: int, kind: StringName) -> Array:
	return _table.view(side).log_entries.filter(func(e: LogEntry) -> bool: return e.kind == kind)


## Everything [param side] was sent, with ids replaced by side numbers, so games can be compared.
func _messages(side: int) -> String:
	var text := var_to_str(_table.seen[side])
	for other in _table.sides.size():
		text = text.replace(_table.id(other), "side %d" % other)
	return text


func test_it_ask_05_st_12_attacking_the_mayor() -> void:
	const MAYOR := 4
	var messages := []
	for target: int in [MAYOR, SLAYER]:
		var role_ids := ROLE_IDS.duplicate()
		role_ids[MAYOR - 1] = Roles.MAYOR
		await _start(role_ids)
		await _table.next_phase(Phases.NIGHT)
		await _wake(IMP)
		_table.seen[IMP].clear()

		await _table.send(IMP, RequestKinds.PICK, _picks(target))
		assert_eq(_question().has("reason"), target == MAYOR, "only the Mayor needs a choice")
		assert_eq(_table.seen[IMP].size(), 1)
		await _table.confirm()
		assert_eq(_question(), {}, "one tap each")
		messages.append(_messages(IMP).replace("side %d" % target, "target"))
		await _start_over()

	# The target's place in the list of players is the only difference
	for i in 2:
		messages[i] = messages[i].replace("side 4", "target").replace("side 5", "target")
	assert_eq(messages[0], messages[1])


func test_it_ask_06_st_12_every_shot_looks_the_same() -> void:
	const RECLUSE := 4
	const BLUFFER := 6
	var shapes := []
	for shot: Array in [[SLAYER, RECLUSE], [SLAYER, MONK], [BLUFFER, RECLUSE]]:
		# Without the Empath, because 7 players can't have an Outsider
		var role_ids := ROLE_IDS.slice(0, 6)
		role_ids[RECLUSE - 1] = Roles.RECLUSE
		await _start(role_ids)
		await _table.next_phase(Phases.TALKS)
		_table.seen[MONK].clear()

		await _table.send(shot[0], RequestKinds.CLAIM, _at(shot[1]))
		assert_eq(_question().has("reason"), shot == [SLAYER, RECLUSE])
		var expected := _waiting(RequestKinds.CLAIM, shot[0], shot[1])
		for side in range(IMP, BLUFFER + 1):
			assert_eq(_table.view(side).waiting(), expected)
			assert_eq(_table.view(side).question(), {})
		await _table.confirm()
		assert_eq(_question(), {})
		assert_eq(_table.view(MONK).waiting(), {})
		shapes.append(
			_table.seen[MONK].map(
				func(m: Dictionary) -> Array: return [m["state"]["waiting"].size(), m["log"].size()]
			)
		)
		await _start_over()
	assert_eq(shapes[0], shapes[1])
	assert_eq(shapes[0], shapes[2])


func test_it_ask_10_st_12_a_pick_is_sent_back() -> void:
	await _start()
	await _wake(POISONER)
	await _table.send(POISONER, RequestKinds.PICK, _picks(MONK))
	assert_eq(_table.view(POISONER).waiting(), _waiting(RequestKinds.PICK, POISONER, MONK))
	assert_eq(_question()["action"], _table.view(POISONER).waiting())
	assert_eq(_question()["winner"], Winners.NONE)

	assert_eq(await _table.send_back(), OK)
	assert_eq(_table.view(POISONER).waiting(), {})
	assert_eq(_table.view(POISONER).awake()["pick_count"], 1, "still awake")
	assert_eq(_log(HOST, LogKinds.PICKED), [])
	assert_false(_table.player(MONK).has_status(Statuses.POISONED))

	await _table.act(POISONER, RequestKinds.PICK, _picks(EMPATH))
	assert_false(_table.player(MONK).has_status(Statuses.POISONED))
	assert_true(_table.player(EMPATH).has_status(Statuses.POISONED))


func test_it_ask_13_st_12_one_at_a_time() -> void:
	await _start()
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.send(MONK, RequestKinds.NOMINATE, _at(IMP))
	assert_eq(await _table.send(EMPATH, RequestKinds.NOMINATE, _at(SLAYER)), WAITING)
	assert_eq(await _table.send(EMPATH, RequestKinds.CLAIM, _at(SLAYER)), WAITING)
	assert_eq(_table.view(IMP).phase(), Phases.NOMINATIONS)
	await _table.confirm()
	assert_eq(_table.view(IMP).vote()["nominator"], _table.id(MONK))

	# A claim during the vote doesn't stop anyone from voting
	await _table.send(EMPATH, RequestKinds.CLAIM, _at(SLAYER))
	assert_eq(await _table.send(MONK, RequestKinds.RAISE_HAND), OK)
	assert_eq(await _table.send(POISONER, RequestKinds.RAISE_HAND), OK)
	assert_eq(await _table.send(POISONER, RequestKinds.LOWER_HAND), OK)
	assert_eq(_table.view(IMP).vote()["hands"], [_table.id(MONK)])
	assert_eq(_log(IMP, LogKinds.CLAIMED), [])
	await _table.confirm()
	assert_eq(_log(IMP, LogKinds.CLAIMED).size(), 1)
	assert_eq(_table.view(IMP).vote()["hands"], [_table.id(MONK)])


func test_it_ask_14_st_12_rule_40_the_nominator_leaves() -> void:
	await _start()
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.send(MONK, RequestKinds.NOMINATE, _at(IMP))
	var id := _table.id(MONK)
	_table.sides[MONK].leave_room()
	await _table.until(func() -> bool: return GameManager.player_by_id(id).departed)
	await _table.settle()
	assert_eq(_question(), {})
	assert_eq(_table.view(EMPATH).waiting(), {})
	assert_eq(await _table.act(EMPATH, RequestKinds.NOMINATE, _at(IMP)), OK, "still possible")


func test_it_ask_16_st_12_an_execution_would_end_the_game() -> void:
	await _start()
	await _table.vote(MONK, IMP, [MONK, UNDERTAKER, SLAYER, VIRGIN])
	var before := _table.seen.map(func(messages: Array) -> int: return messages.size())
	await _table.send(HOST, RequestKinds.NEXT_PHASE)
	assert_eq(_question()["winner"], Winners.GOOD)
	assert_eq(_question()["action"]["kind"], RequestKinds.NEXT_PHASE)
	for side in range(IMP, EMPATH + 1):
		assert_eq(_table.seen[side].size(), before[side], "side %d learns nothing" % side)
	assert_true(_table.player(IMP).alive)

	# They can think again, or go through with it
	assert_eq(await _table.send_back(), OK)
	assert_eq(_table.view(HOST).phase(), Phases.NOMINATIONS)
	await _table.send(HOST, RequestKinds.NEXT_PHASE)
	await _table.confirm()
	assert_eq(_table.view(EMPATH).winner(), Winners.GOOD)


func test_it_ask_17_st_06_rule_12_the_living_come_first() -> void:
	const RAVENKEEPER := 4
	var role_ids := ROLE_IDS.duplicate()
	role_ids[RAVENKEEPER - 1] = Roles.RAVENKEEPER
	await _start(role_ids)
	await _table.vote(MONK, POISONER, [MONK, SLAYER, VIRGIN, EMPATH])
	await _table.next_phase(Phases.NIGHT)
	await _wake(IMP)
	await _table.act(IMP, RequestKinds.PICK, _picks(RAVENKEEPER))
	await _wake(RAVENKEEPER)

	var expected := [IMP, MONK, RAVENKEEPER, SLAYER, VIRGIN, EMPATH, POISONER].map(_table.id)
	assert_eq(_table.view(RAVENKEEPER).awake()["targets"], expected, "tonight's victim included")
	assert_eq(_table.view(HOST).awake()["targets"], expected)


func test_it_ask_18_st_16_picking_for_someone() -> void:
	await _start()
	await _table.next_phase(Phases.NIGHT)
	await _wake(MONK)
	var before := _table.seen.map(func(messages: Array) -> int: return messages.size())
	assert_eq(await _do_for(MONK, RequestKinds.PICK, _picks(SLAYER)), OK)
	assert_eq(_question(), {}, "they already said yes")
	assert_true(_table.player(SLAYER).has_status(Statuses.PROTECTED))

	var picked: Dictionary = _log(MONK, LogKinds.PICKED)[0].data
	assert_eq(picked["targets"], [_table.id(SLAYER)])
	assert_true(picked["is_by_storyteller"])
	assert_eq(_table.view(MONK).awake(), {})
	for side: int in [IMP, POISONER, UNDERTAKER, SLAYER, VIRGIN, EMPATH]:
		assert_eq(_table.seen[side].size(), before[side])


func test_it_ask_19_st_16_picks_that_are_not_allowed() -> void:
	await _start()
	await _table.next_phase(Phases.NIGHT)
	assert_eq(await _do_for(MONK, RequestKinds.PICK, _picks(SLAYER)), NOT_NOW, "nobody is awake")
	await _wake(MONK)
	assert_eq(await _do_for(IMP, RequestKinds.PICK, _picks(SLAYER)), NOT_NOW, "asleep")
	assert_eq(await _do_for(MONK, RequestKinds.PICK, _picks(MONK)), NOT_NOW, "not themselves")
	assert_eq(await _do_for(MONK, RequestKinds.PICK), BAD_REQUEST)
	for player: Variant in [&"nobody", "", 7, null, _table.id(HOST)]:
		var data := _picks(SLAYER)
		data["player"] = player
		assert_eq(await _table.send(HOST, RequestKinds.PICK, data), BAD_REQUEST, str(player))
	assert_eq(await _table.send(HOST, RequestKinds.PICK, _picks(SLAYER)), BAD_REQUEST)

	await _table.send(MONK, RequestKinds.PICK, _picks(EMPATH))
	assert_eq(await _do_for(MONK, RequestKinds.PICK, _picks(SLAYER)), WAITING)
	assert_eq(await _table.confirm(), OK)
	assert_false(_table.player(SLAYER).has_status(Statuses.PROTECTED))
	assert_true(_table.player(EMPATH).has_status(Statuses.PROTECTED))


func test_it_ask_20_net_07_picking_for_another_player() -> void:
	await _start()
	var data := _picks(MONK)
	data["player"] = _table.id(POISONER)
	assert_eq(await _table.send(MONK, RequestKinds.PICK, data), NOT_ALLOWED, "nobody is awake")
	await _wake(POISONER)
	assert_eq(await _table.send(MONK, RequestKinds.PICK, data), NOT_ALLOWED)
	await _table.send(POISONER, RequestKinds.PICK, _picks(EMPATH))
	assert_eq(await _table.send(MONK, RequestKinds.PICK, data), NOT_ALLOWED)
	assert_eq(_question()["action"]["targets"], [_table.id(EMPATH)])


func test_it_ask_21_st_16_acting_for_someone_by_day() -> void:
	await _start()
	await _table.next_phase(Phases.NOMINATIONS)
	assert_eq(await _do_for(MONK, RequestKinds.NOMINATE, _at(IMP)), OK)
	assert_eq(_question(), {})
	var nominated: Dictionary = _log(EMPATH, LogKinds.NOMINATED)[0].data
	assert_eq(nominated["nominator"], _table.id(MONK))
	assert_true(nominated["is_by_storyteller"])

	assert_eq(await _do_for(EMPATH, RequestKinds.RAISE_HAND), OK)
	assert_eq(await _do_for(MONK, RequestKinds.RAISE_HAND), OK)
	assert_eq(await _do_for(MONK, RequestKinds.LOWER_HAND), OK)
	assert_eq(_table.view(IMP).vote()["hands"], [_table.id(EMPATH)])

	# Nobody else sees that this one waits, but it ends the game
	assert_eq(await _do_for(SLAYER, RequestKinds.CLAIM, _at(IMP)), OK)
	assert_eq(_question()["winner"], Winners.GOOD)
	assert_eq(_table.view(EMPATH).waiting(), {})
	await _table.confirm()
	assert_eq(_table.view(EMPATH).winner(), Winners.GOOD)
	assert_true(_log(EMPATH, LogKinds.CLAIMED)[0].data["is_by_storyteller"])


func test_it_ask_22_st_16_the_same_limits() -> void:
	await _start()
	await _table.vote(MONK, SLAYER, [MONK, UNDERTAKER, VIRGIN, EMPATH])
	assert_eq(await _do_for(MONK, RequestKinds.NOMINATE, _at(IMP)), NOT_NOW, "already did")
	await _table.next_phase(Phases.NIGHT)
	await _table.next_phase(Phases.NOMINATIONS)
	assert_eq(await _do_for(SLAYER, RequestKinds.NOMINATE, _at(IMP)), NOT_NOW, "dead")
	assert_eq(await _do_for(SLAYER, RequestKinds.CLAIM, _at(IMP)), NOT_NOW, "dead")
	assert_eq(await _do_for(MONK, RequestKinds.RAISE_HAND), NOT_NOW, "no vote")


func test_it_ask_23_net_04_nominating_in_someone_elses_name() -> void:
	await _start()
	await _table.next_phase(Phases.NOMINATIONS)
	var data := _at(IMP)
	for name: Variant in [_table.id(MONK), &"nobody", 7, null]:
		data["player"] = name
		assert_eq(await _table.send(EMPATH, RequestKinds.NOMINATE, data), NOT_ALLOWED, str(name))
	assert_eq(_question(), {})

	data["player"] = _table.id(EMPATH)
	assert_eq(await _table.act(EMPATH, RequestKinds.NOMINATE, data), OK, "their own name is fine")
	assert_false(_log(IMP, LogKinds.NOMINATED)[0].data.has("is_by_storyteller"))


func test_it_ask_30_st_12_sending_back_the_wrong_thing() -> void:
	await _table.open(7)
	await _table.start_game(ROLE_IDS, false)
	assert_eq(await _table.send_back(), NOT_NOW, "the game has to start")
	await _table.confirm_all()

	await _table.next_phase(Phases.NOMINATIONS)
	assert_eq(await _table.send(HOST, RequestKinds.SEND_BACK, {"question": 1}), NOT_NOW)
	await _table.send(MONK, RequestKinds.NOMINATE, _at(IMP))
	var number: int = _question()["number"]
	for data: Dictionary in [{}, {"question": "1"}, {"question": null}]:
		assert_eq(await _table.send(HOST, RequestKinds.SEND_BACK, data), BAD_REQUEST)
	assert_eq(await _table.send(HOST, RequestKinds.SEND_BACK, {"question": number - 1}), NOT_NOW)
	assert_eq(await _table.send(IMP, RequestKinds.SEND_BACK, {"question": number}), NOT_ALLOWED)
	assert_eq(await _table.confirm("yes"), BAD_REQUEST, "nothing to choose here")
	assert_eq(_question()["number"], number)

	# A slow double click must not send back the next nomination
	await _table.send_back()
	await _table.send(EMPATH, RequestKinds.NOMINATE, _at(IMP))
	assert_eq(await _table.send(HOST, RequestKinds.SEND_BACK, {"question": number}), NOT_NOW)
	assert_eq(_table.view(IMP).waiting(), _waiting(RequestKinds.NOMINATE, EMPATH, IMP))


func test_it_ask_31_net_07_sleepers_notice_nothing() -> void:
	await _start()
	await _wake(POISONER)
	var requests := [
		[RequestKinds.PICK, _picks(IMP)],
		[RequestKinds.PICK, {}],
		[RequestKinds.CLAIM, _at(IMP)],
		[RequestKinds.CLAIM, {}],
		[RequestKinds.NOMINATE, {"target": &"nobody"}],
		[RequestKinds.RAISE_HAND, {}],
	]
	var answers := []
	for request: Array in requests:
		answers.append(await _table.send(MONK, request[0], request[1]))

	var before := _table.seen.map(func(messages: Array) -> int: return messages.size())
	await _table.send(POISONER, RequestKinds.PICK, _picks(EMPATH))
	for i in requests.size():
		var reason := await _table.send(MONK, requests[i][0], requests[i][1])
		assert_eq(reason, answers[i], str(requests[i]))
	for side: int in [IMP, MONK, UNDERTAKER, SLAYER, VIRGIN, EMPATH]:
		assert_eq(_table.seen[side].size(), before[side])
	await _table.confirm()
	for side: int in [IMP, MONK, UNDERTAKER, SLAYER, VIRGIN, EMPATH]:
		assert_eq(_table.seen[side].size(), before[side])


func test_it_ask_32_st_12_the_answer_ends_the_game() -> void:
	const RECLUSE := 2
	await _start(
		[Roles.IMP, Roles.RECLUSE, Roles.SLAYER, Roles.POISONER, Roles.MONK, Roles.UNDERTAKER]
	)
	for victim: int in [4, 5, 6]:
		await _table.vote(1, victim, [1, 2, 3])
		await _table.next_phase(Phases.NIGHT)
		await _table.next_phase(Phases.TALKS)

	# 3 are alive. If the Recluse registers as the Imp, only 2 are left and evil wins
	await _table.send(3, RequestKinds.CLAIM, _at(RECLUSE))
	assert_eq(_question()["reason"], ChoiceReasons.RECLUSE_MISREGISTER)
	await _table.confirm(Roles.IMP)
	assert_eq(_question()["winner"], Winners.EVIL)
	assert_eq(_table.view(1).winner(), Winners.NONE)

	# Back to the choice, then take the other one
	await _table.send(HOST, RequestKinds.UNDO)
	assert_eq(_question()["reason"], ChoiceReasons.RECLUSE_MISREGISTER)
	await _table.confirm(Roles.RECLUSE)
	assert_eq(_question(), {})
	assert_eq(_table.view(1).winner(), Winners.NONE)
	assert_eq(_log(1, LogKinds.CLAIMED).size(), 1)


func test_it_ask_33_st_12_rule_40_the_game_ends_meanwhile() -> void:
	await _start()
	await _wake(POISONER)
	await _table.send(POISONER, RequestKinds.PICK, _picks(MONK))
	var id := _table.id(IMP)
	_table.sides[IMP].leave_room()
	await _table.until(func() -> bool: return GameManager.player_by_id(id).departed)
	await _table.settle()
	assert_eq(_table.view(MONK).winner(), Winners.GOOD)
	assert_eq(_question(), {})
	assert_eq(_table.view(POISONER).waiting(), {})


func test_it_ask_34_st_12_a_reconnecting_picker_still_waits() -> void:
	var service := FakeService.new()
	_table.new_transport = service.transport
	await _start()
	await _wake(POISONER)
	await _table.send(POISONER, RequestKinds.PICK, _picks(MONK))
	await _table.drop(POISONER)
	await _table.bring_back(POISONER)
	assert_eq(_table.view(POISONER).waiting(), _waiting(RequestKinds.PICK, POISONER, MONK))
	assert_eq(await _table.confirm(), OK)
	assert_true(_table.player(MONK).has_status(Statuses.POISONED))


func test_it_ask_35_st_12_the_storytellers_own_question_stays_secret() -> void:
	await _start()
	await _table.vote(MONK, IMP, [MONK, UNDERTAKER, SLAYER, VIRGIN])
	await _table.send(HOST, RequestKinds.NEXT_PHASE)
	assert_eq(_question()["winner"], Winners.GOOD)

	# "Wait for the Storyteller" would tell them that executing the Imp ends the game
	assert_eq(await _table.send(EMPATH, RequestKinds.CLAIM, _at(MONK)), NOT_NOW)
	assert_eq(await _table.send(EMPATH, RequestKinds.NOMINATE, _at(MONK)), NOT_NOW)
	assert_eq(await _do_for(EMPATH, RequestKinds.CLAIM, _at(MONK)), WAITING, "they know")
	assert_eq(_question()["winner"], Winners.GOOD, "still the same question")


func test_it_ask_36_st_12_rule_40_the_picker_is_marked_as_gone() -> void:
	await _start()
	await _wake(POISONER)
	assert_eq(await _table.send(POISONER, RequestKinds.PICK, _picks(MONK)), OK)
	var poisoner := {"member": _table.id(POISONER)}
	await _table.drop(POISONER)
	assert_eq(await _table.send(HOST, RequestKinds.MARK_GONE, poisoner), OK)
	assert_eq(_question(), {})
	assert_eq(_table.view(HOST).waiting(), {})
	assert_false(_table.player(MONK).has_status(Statuses.POISONED))

	# Nobody can choose for them anymore, so the night goes on without them
	assert_eq(_table.view(HOST).awake(), {})
	assert_eq(await _table.send(HOST, RequestKinds.WAKE_NEXT, {"awake": &""}), OK)
	assert_eq(_table.view(HOST).awake()["player"], _table.id(EMPATH))


func test_it_ask_37_st_12_rule_40_the_saint_leaves_before_the_answer() -> void:
	const SAINT := 4
	var role_ids := ROLE_IDS.duplicate()
	role_ids.insert(SAINT - 1, Roles.SAINT)
	await _start(role_ids)
	await _table.vote(MONK, SAINT, [IMP, POISONER, MONK, SAINT])
	assert_eq(await _table.send(HOST, RequestKinds.NEXT_PHASE), OK)
	assert_eq(_question()["winner"], Winners.EVIL)

	await _leave(SAINT)
	assert_eq(_question(), {})
	assert_eq(GameManager.phase, Phases.NOMINATIONS, "nobody said yes")
	assert_eq(await _table.send(HOST, RequestKinds.NEXT_PHASE), OK)
	assert_eq(GameManager.phase, Phases.DUSK)


func test_it_ask_38_st_12_rule_40_a_players_action_still_waits() -> void:
	await _start()
	await _table.next_phase(Phases.TALKS)
	await _table.send(SLAYER, RequestKinds.CLAIM, {"target": _table.id(IMP)})
	assert_eq(_question()["winner"], Winners.GOOD)
	await _leave(EMPATH)
	assert_eq(_question()["winner"], Winners.GOOD, "asked again")
	assert_eq(await _table.confirm(), OK)
	assert_eq(GameManager.winner, Winners.GOOD)


func _leave(side: int) -> void:
	var id := _table.id(side)
	_table.sides[side].leave_room()
	await _table.until(func() -> bool: return GameManager.player_by_id(id).departed)
	await _table.settle()
