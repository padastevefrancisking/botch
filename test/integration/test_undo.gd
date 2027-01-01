# gdlint:disable=max-public-methods
extends GutTest
## IT-UNDO: the Storyteller takes back a step (ST-13). Side 0 is the host and the Storyteller, and
## the players are 1 Imp, 2 Poisoner, 3 Monk, 4 Undertaker, 5 Slayer, 6 Virgin and 7 Empath.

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

var _table: OnlineTable


func before_each() -> void:
	_table = add_child_autofree(OnlineTable.new())


func after_each() -> void:
	await _table.close()


func _start() -> void:
	await _table.open(ROLE_IDS.size())
	await _table.start_game(ROLE_IDS)


func _undo() -> StringName:
	return await _table.send(HOST, RequestKinds.UNDO)


func _pick(side: int, target: int) -> StringName:
	return await _table.act(side, RequestKinds.PICK, {"targets": [_table.id(target)]})


func _wake(side: int) -> void:
	while _table.view(HOST).awake().get("player") != _table.id(side):
		assert_eq(await _table.send(HOST, RequestKinds.WAKE_NEXT), OK)
		if _table.view(HOST).awake().is_empty():
			fail_test("side %d never woke" % side)
			return


func _target(side: int) -> Dictionary:
	return {"target": _table.id(side)}


func _log(side: int, kind: StringName) -> Array:
	return _table.view(side).log_entries.filter(func(e: LogEntry) -> bool: return e.kind == kind)


## Everything there is to know about the game, to compare two moments. Leaves out the notes about
## what was undone, since those are the one thing undoing adds.
func _everything() -> Dictionary:
	var state: Dictionary = _table.view(HOST)._state.duplicate(true)
	state.erase("undo")
	var entries := _table.view(HOST).log_entries.filter(
		func(e: LogEntry) -> bool: return e.kind not in [LogKinds.UNDONE, LogKinds.WENT_BACK]
	)
	state["log"] = entries.map(func(e: LogEntry) -> Dictionary: return e.to_view())
	return state


func test_it_undo_01_st_13_poisoners_pick() -> void:
	await _start()
	await _wake(POISONER)
	var before := _everything()
	await _pick(POISONER, EMPATH)
	assert_true(_table.player(EMPATH).has_status(Statuses.POISONED))

	assert_eq(await _undo(), OK)
	assert_false(_table.player(EMPATH).has_status(Statuses.POISONED))
	assert_eq(_everything(), before)

	assert_eq(await _pick(POISONER, MONK), OK, "awake again")
	assert_true(_table.player(MONK).has_status(Statuses.POISONED))
	assert_false(_table.player(EMPATH).has_status(Statuses.POISONED))


func test_it_undo_02_st_13_imp_who_killed_themselves() -> void:
	await _start()
	await _table.next_phase(Phases.NIGHT)
	await _wake(IMP)
	var told := _log(POISONER, LogKinds.TOLD).size()
	await _pick(IMP, IMP)
	assert_eq(_table.player(POISONER).role.id, Roles.IMP)
	assert_eq(_table.view(POISONER).role_id(), Roles.IMP)

	await _undo()
	assert_true(_table.player(IMP).alive)
	assert_eq(_table.player(POISONER).role.id, Roles.POISONER)
	assert_eq(_table.view(POISONER).role_id(), Roles.POISONER)
	assert_eq(_log(POISONER, LogKinds.TOLD).size(), told, "nothing about being the Imp")

	# The Imp can attack again, and there is no second Imp left over
	await _pick(IMP, POISONER)
	assert_false(_table.player(POISONER).alive)
	await _table.next_phase(Phases.TALKS)
	await _table.act(SLAYER, RequestKinds.CLAIM, _target(IMP))
	assert_eq(_table.view(HOST).winner(), Winners.GOOD)


func test_it_undo_03_st_13_closed_vote() -> void:
	await _start()
	await _table.next_phase(Phases.NIGHT)
	await _wake(IMP)
	await _pick(IMP, MONK)
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.act(SLAYER, RequestKinds.NOMINATE, _target(IMP))
	for side: int in [MONK, SLAYER, EMPATH, VIRGIN]:
		await _table.send(side, RequestKinds.RAISE_HAND)
	await _table.send(HOST, RequestKinds.NEXT_PHASE)
	assert_false(_table.view(MONK).player(_table.id(MONK))["has_ghost_vote"])
	assert_eq(_table.view(MONK).on_block(), _table.id(IMP))

	await _undo()
	var hands := [_table.id(MONK), _table.id(SLAYER), _table.id(VIRGIN), _table.id(EMPATH)]
	assert_eq(_table.view(MONK).phase(), Phases.VOTING)
	assert_eq(_table.view(MONK).vote()["hands"], hands)
	assert_true(_table.view(MONK).player(_table.id(MONK))["has_ghost_vote"])
	assert_eq(_table.view(MONK).on_block(), &"")
	assert_eq(await _table.send(MONK, RequestKinds.LOWER_HAND), OK)


func test_it_undo_04_st_13_abilities_that_work_once() -> void:
	await _start()
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.act(SLAYER, RequestKinds.CLAIM, _target(MONK))
	await _undo()
	assert_eq(_log(MONK, LogKinds.CLAIMED), [], "nobody claimed anything")

	await _table.act(MONK, RequestKinds.NOMINATE, _target(VIRGIN))
	assert_false(_table.player(MONK).alive, "executed")
	await _undo()
	assert_true(_table.player(MONK).alive)
	assert_null(GameManager.day.executed)

	await _table.act(EMPATH, RequestKinds.NOMINATE, _target(VIRGIN))
	assert_false(_table.player(EMPATH).alive, "the Virgin's ability is unused again")
	await _table.act(SLAYER, RequestKinds.CLAIM, _target(IMP))
	assert_false(_table.player(IMP).alive, "so is the Slayer's")


func test_it_undo_05_st_13_phase_change_keeps_its_time() -> void:
	await _start()
	await _table.next_phase(Phases.DISCUSSION)
	await _table.send(HOST, RequestKinds.CHANGE_TIMER, {"seconds": 400})
	await _table.send(HOST, RequestKinds.PAUSE_TIMER, {"is_paused": true})
	var left := _table.view(MONK).time_left()
	await _table.send(HOST, RequestKinds.NEXT_PHASE)
	assert_lt(_table.view(MONK).time_left(), 100.0)

	await _undo()
	assert_eq(_table.view(MONK).phase(), Phases.DISCUSSION)
	assert_almost_eq(_table.view(MONK).time_left(), left, 0.1)
	assert_true(_table.view(MONK).is_timer_paused())


func test_it_undo_06_st_13_not_past_the_start_of_the_day() -> void:
	await _start()
	await _wake(POISONER)
	await _pick(POISONER, MONK)
	await _table.send(HOST, RequestKinds.NEXT_PHASE)
	assert_eq(_table.view(HOST).phase(), Phases.DAWN)

	# Pressed by accident, so back to the night, and everything in it can be undone too
	await _undo()
	assert_eq(_table.view(HOST).phase(), Phases.FIRST_NIGHT)
	assert_true(_table.player(MONK).has_status(Statuses.POISONED))
	await _undo()
	assert_false(_table.player(MONK).has_status(Statuses.POISONED))

	# Once something happened by day, the night is settled, even if that is undone
	await _table.next_phase(Phases.TALKS)
	await _undo()
	assert_eq(_table.view(HOST).phase(), Phases.DAWN)
	assert_eq(await _undo(), NOT_NOW)
	assert_eq(_table.view(HOST).undo(), {})
	assert_eq(_table.view(HOST).phase(), Phases.DAWN)

	# The night that follows can be taken back until something happens in it
	await _table.next_phase(Phases.NIGHT)
	await _undo()
	assert_eq(_table.view(HOST).phase(), Phases.DUSK)
	await _table.next_phase(Phases.NIGHT)
	await _table.send(HOST, RequestKinds.WAKE_NEXT)
	await _undo()
	assert_eq(await _undo(), NOT_NOW)
	assert_eq(_table.view(HOST).phase(), Phases.NIGHT)


func test_it_undo_07_st_13_rule_40_someone_left_since() -> void:
	await _start()
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.act(SLAYER, RequestKinds.CLAIM, _target(MONK))
	var id := _table.id(EMPATH)
	_table.sides[EMPATH].leave_room()
	await _table.until(func() -> bool: return GameManager.player_by_id(id).departed)

	await _undo()
	assert_eq(_log(MONK, LogKinds.CLAIMED), [])
	assert_true(GameManager.player_by_id(id).departed)
	assert_true(_table.view(MONK).player(id)["departed"])

	# Leaving wasn't a step, so the next one back is the phase
	await _undo()
	assert_eq(_table.view(MONK).phase(), Phases.DISCUSSION)
	assert_true(GameManager.player_by_id(id).departed)


func test_it_undo_08_st_13_info_already_sent() -> void:
	await _start()
	await _wake(POISONER)
	await _pick(POISONER, EMPATH)
	await _wake(EMPATH)
	await _table.send(HOST, RequestKinds.GIVE_INFO)
	await _table.confirm_all()
	assert_eq(_log(EMPATH, LogKinds.TOLD).size(), 1)

	await _undo()
	assert_eq(_log(EMPATH, LogKinds.TOLD), [])
	assert_false(_table.view(EMPATH).awake().is_empty(), "awake again")

	watch_signals(EventBus)
	await _table.send(HOST, RequestKinds.GIVE_INFO)
	assert_eq(await _table.confirm(2), OK)
	assert_eq(_log(EMPATH, LogKinds.TOLD).size(), 1)
	assert_eq(_log(EMPATH, LogKinds.TOLD)[0].data["info"]["count"], 2)
	assert_signal_emit_count(EventBus, "info_received", 1, "it's news again")

	var undone := _log(HOST, LogKinds.UNDONE)
	assert_eq(undone.size(), 1)
	assert_eq(undone[0].data["kind"], RequestKinds.GIVE_INFO)
	assert_eq(undone[0].data["entries"][0]["data"]["info"]["count"], 1, "what they saw before")


func test_it_undo_19_st_13_choices_from_before_the_first_night() -> void:
	await _start()
	var bluffs: Array = _log(IMP, LogKinds.TOLD)[0].data["info"]["bluffs"]
	await _wake(POISONER)
	await _pick(POISONER, MONK)

	# All the way back to the Demon's bluffs, which can now be others
	while _table.view(HOST).question().is_empty():
		assert_eq(await _undo(), OK)
	assert_eq(_table.view(IMP).phase(), Phases.SETUP)
	assert_eq(_log(IMP, LogKinds.TOLD), [])
	assert_eq(await _undo(), NOT_NOW, "that was the first question")
	var others := [Roles.CHEF, Roles.SAINT, Roles.MAYOR]
	assert_ne(others, bluffs)
	assert_eq(await _table.confirm(others), OK)
	assert_eq(_log(IMP, LogKinds.TOLD)[0].data["info"]["bluffs"], others)
	assert_false(_table.view(IMP).has_timer(), "nights have no timer")

	await _table.next_phase(Phases.TALKS)
	await _undo()
	assert_eq(await _undo(), NOT_NOW, "settled once the day has begun")


func test_it_undo_09_st_13_net_07_at_night_nobody_else_notices() -> void:
	await _start()
	await _wake(EMPATH)
	await _table.send(HOST, RequestKinds.GIVE_INFO)
	await _table.confirm_all()
	var others := [IMP, POISONER, MONK, UNDERTAKER, SLAYER, VIRGIN]
	var before := others.map(func(side: int) -> int: return _table.seen[side].size())

	await _undo()
	assert_eq(others.map(func(side: int) -> int: return _table.seen[side].size()), before)
	assert_eq(_log(EMPATH, LogKinds.WENT_BACK), [], "not even an announcement")


func test_it_undo_10_st_13_nothing_to_undo() -> void:
	# Too few players for bluffs, so the Storyteller had nothing to choose either
	await _table.open(5)
	await _table.start_game(ROLE_IDS.slice(0, 5))
	var before := _everything()
	assert_eq(_table.view(HOST).undo(), {})
	assert_eq(await _undo(), NOT_NOW, "the game has only just started")
	assert_eq(_everything(), before)

	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	await _table.send(HOST, RequestKinds.REVEAL_ROLES, {"player": _table.id(MONK)})
	assert_eq(_table.view(HOST).undo(), {})
	assert_eq(await _undo(), NOT_NOW, "everyone has seen the Monk's role")
	assert_eq(_table.view(HOST).winner(), Winners.EVIL)


func test_it_undo_11_st_13_undo_a_whole_night_and_repeat_it() -> void:
	await _start()
	await _table.vote(SLAYER, UNDERTAKER, [MONK, SLAYER, EMPATH, VIRGIN])
	await _table.next_phase(Phases.NIGHT)
	var dusk := _everything()
	var picks := {POISONER: [EMPATH], MONK: [SLAYER], IMP: [VIRGIN]}
	await _table.play_night(picks)
	var end := _everything()
	assert_ne(end, dusk)

	while not _table.view(HOST).undo().is_empty():
		await _undo()
	assert_eq(_everything(), dusk)

	await _table.play_night(picks)
	assert_eq(_everything(), end)


func test_it_undo_12_st_13_action_that_ended_the_game() -> void:
	await _start()
	await _table.vote(MONK, IMP, [MONK, UNDERTAKER, SLAYER, VIRGIN])
	await _table.next_phase(Phases.GAME_OVER)
	var over := _everything()
	assert_eq(_table.view(EMPATH).winner(), Winners.GOOD)
	assert_true(_table.view(HOST).undo()["was_seen"])

	assert_eq(await _undo(), OK)
	for side: int in [HOST, EMPATH]:
		assert_eq(_table.view(side).phase(), Phases.NOMINATIONS)
		assert_eq(_table.view(side).winner(), Winners.NONE)
		assert_eq(_table.view(side).on_block(), _table.id(IMP))
		assert_true(_table.view(side).player(_table.id(IMP))["alive"])
	assert_between(_table.view(EMPATH).time_left(), 1.0, 60.0)

	# The game really goes on, and can end the same way again
	assert_eq(await _table.act(EMPATH, RequestKinds.CLAIM, _target(MONK)), OK)
	await _undo()
	await _table.next_phase(Phases.GAME_OVER)
	assert_eq(_everything(), over)


func test_it_undo_20_st_13_the_winner_declared_at_night() -> void:
	await _start()
	await _wake(POISONER)
	await _pick(POISONER, MONK)
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	assert_eq(await _undo(), OK)
	assert_eq(_table.view(IMP).phase(), Phases.FIRST_NIGHT)
	assert_true(_table.player(MONK).has_status(Statuses.POISONED))
	assert_false(_table.view(IMP).has_timer(), "nights have no timer")
	assert_eq(_log(IMP, LogKinds.WENT_BACK).size(), 1, "everyone saw the game end")


func test_it_undo_13_st_13_says_what_it_takes_back() -> void:
	await _start()
	await _wake(POISONER)
	await _pick(POISONER, MONK)
	var next := _table.view(HOST).undo()
	assert_eq(next["kind"], RequestKinds.PICK)
	assert_eq(next["player"], _table.id(POISONER))
	assert_eq(next["entries"][0]["data"]["targets"], [_table.id(MONK)])
	assert_false(next["was_seen"])

	await _wake(EMPATH)
	assert_eq(_table.view(HOST).undo()["kind"], RequestKinds.WAKE_NEXT)
	await _table.send(HOST, RequestKinds.GIVE_INFO)
	await _table.confirm_all()
	assert_true(_table.view(HOST).undo()["was_seen"], "the Empath may have read it")

	await _table.next_phase(Phases.DAWN)
	assert_true(_table.view(HOST).undo()["was_seen"], "everyone heard who died")
	await _table.next_phase(Phases.NOMINATIONS)
	assert_false(_table.view(HOST).undo()["was_seen"])
	await _table.act(EMPATH, RequestKinds.CLAIM, _target(IMP))
	assert_true(_table.view(HOST).undo()["was_seen"])

	for side in range(IMP, EMPATH + 1):
		assert_eq(_table.view(side).undo(), {})


func test_it_undo_14_st_13_net_04_players_may_not() -> void:
	await _start()
	await _wake(POISONER)
	await _pick(POISONER, MONK)
	var before := _everything()
	assert_eq(await _table.send(POISONER, RequestKinds.UNDO), RefuseReasons.NOT_ALLOWED)
	assert_eq(_everything(), before)


func test_it_undo_15_st_13_by_day_everyone_is_told() -> void:
	await _start()
	await _table.next_phase(Phases.TALKS)
	await _table.act(EMPATH, RequestKinds.CLAIM, _target(IMP))
	await _undo()
	for side: int in [IMP, EMPATH]:
		assert_eq(_log(side, LogKinds.WENT_BACK).size(), 1)
		assert_eq(_log(side, LogKinds.WENT_BACK)[0].data, {})
		assert_eq(_log(side, LogKinds.UNDONE), [])

	# It stays announced after more steps, and after going back again
	await _table.send(HOST, RequestKinds.NEXT_PHASE)
	await _undo()
	assert_eq(_log(IMP, LogKinds.WENT_BACK).size(), 2)
	assert_eq(_log(HOST, LogKinds.UNDONE).size(), 2)


func test_it_undo_16_st_13_nomination_with_hands_up() -> void:
	await _start()
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.act(MONK, RequestKinds.NOMINATE, _target(IMP))
	await _table.send(MONK, RequestKinds.RAISE_HAND)
	await _table.send(EMPATH, RequestKinds.RAISE_HAND)

	await _undo()
	assert_eq(_table.view(IMP).phase(), Phases.NOMINATIONS)
	assert_eq(_table.view(IMP).vote(), {})
	assert_eq(await _table.act(MONK, RequestKinds.NOMINATE, _target(IMP)), OK)
	assert_eq(_table.view(IMP).vote()["hands"], [], "their hands went with the vote")


func test_it_undo_17_st_13_st_05_timer_is_left_alone() -> void:
	await _start()
	await _table.next_phase(Phases.TALKS)
	await _table.act(EMPATH, RequestKinds.CLAIM, _target(IMP))
	await _table.send(HOST, RequestKinds.CHANGE_TIMER, {"seconds": 100})
	await _table.send(HOST, RequestKinds.PAUSE_TIMER, {"is_paused": true})
	var left := _table.view(MONK).time_left()
	await _undo()
	assert_true(_table.view(MONK).is_timer_paused())
	assert_almost_eq(_table.view(MONK).time_left(), left, 0.1)

	# Time ran out in this phase. Going back to it must not start the clock or ring it again
	await _table.send(HOST, RequestKinds.PAUSE_TIMER, {"is_paused": false})
	GameManager.timer.start(0.01)
	watch_signals(EventBus)
	await wait_for_signal(EventBus.time_up, 1.0)
	await _table.send(HOST, RequestKinds.NEXT_PHASE)
	await _undo()
	assert_eq(_table.view(MONK).phase(), Phases.TALKS)
	assert_eq(_table.view(MONK).time_left(), 0.0)
	assert_signal_emit_count(EventBus, "time_up", 1, "not again")


func test_it_undo_18_st_13_hands_raised_since() -> void:
	await _start()
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.act(MONK, RequestKinds.NOMINATE, _target(IMP))
	await _table.send(MONK, RequestKinds.RAISE_HAND)
	await _table.act(SLAYER, RequestKinds.CLAIM, _target(MONK))
	await _table.send(EMPATH, RequestKinds.RAISE_HAND)
	await _table.send(MONK, RequestKinds.LOWER_HAND)

	await _undo()
	assert_eq(_log(IMP, LogKinds.CLAIMED), [])
	assert_eq(_table.view(IMP).vote()["hands"], [_table.id(EMPATH)], "the vote went on")


func test_it_undo_21_st_13_hands_stay_in_their_own_vote() -> void:
	await _start()
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.act(MONK, RequestKinds.NOMINATE, _target(IMP))
	await _table.send(MONK, RequestKinds.RAISE_HAND)
	await _table.send(HOST, RequestKinds.NEXT_PHASE)
	await _table.act(SLAYER, RequestKinds.NOMINATE, _target(POISONER))
	await _table.send(EMPATH, RequestKinds.RAISE_HAND)
	await _table.send(MONK, RequestKinds.RAISE_HAND)
	await _table.send(MONK, RequestKinds.LOWER_HAND)

	assert_eq(await _undo(), OK, "the second nomination")
	assert_eq(await _undo(), OK, "closing the first vote")
	assert_eq(_table.view(IMP).vote()["nominee"], _table.id(IMP))
	assert_eq(_table.view(IMP).vote()["hands"], [_table.id(MONK)], "as it was")


func test_it_undo_23_st_13_st_14_a_closed_vote_was_seen() -> void:
	await _start()
	await _table.vote(MONK, IMP, [MONK])
	assert_true(_table.view(HOST).undo()["was_seen"])


func test_it_undo_24_st_13_voters_stay_in_the_same_order() -> void:
	await _start()
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.act(MONK, RequestKinds.NOMINATE, _target(IMP))
	await _table.send(UNDERTAKER, RequestKinds.RAISE_HAND)
	await _table.send(EMPATH, RequestKinds.RAISE_HAND)
	await _table.act(SLAYER, RequestKinds.CLAIM, _target(MONK))
	await _table.send(UNDERTAKER, RequestKinds.LOWER_HAND)
	await _table.send(UNDERTAKER, RequestKinds.RAISE_HAND)
	var hands: Array = _table.view(IMP).vote()["hands"]
	assert_eq(hands, [_table.id(UNDERTAKER), _table.id(EMPATH)], "by seat")

	# Undo plays everything before it again
	await _table.act(VIRGIN, RequestKinds.CLAIM, _target(MONK))
	await _undo()
	assert_eq(_table.view(IMP).vote()["hands"], hands)


func test_it_undo_22_st_13_rule_40_someone_leaving_ended_the_game() -> void:
	await _start()
	await _table.next_phase(Phases.NOMINATIONS)
	await _leave(IMP)
	assert_eq(_table.view(EMPATH).winner(), Winners.GOOD)
	var over := _everything()
	for i in 2:
		assert_eq(await _undo(), RefuseReasons.SOMEONE_LEFT)
		assert_eq(_everything(), over)


func test_it_undo_27_st_13_rule_40_undoing_it_brings_the_game_back() -> void:
	# Four are alive when the Imp attacks
	await _start()
	await _table.next_phase(Phases.NIGHT)
	await _wake(IMP)
	for side: int in [MONK, UNDERTAKER, VIRGIN]:
		await _leave(side)
	await _pick(IMP, SLAYER)
	assert_eq(_table.view(EMPATH).winner(), Winners.NONE)
	await _leave(POISONER)
	assert_eq(_table.view(EMPATH).winner(), Winners.EVIL, "only the Imp and the Empath are left")

	assert_eq(await _undo(), OK)
	assert_eq(_table.view(EMPATH).winner(), Winners.NONE)
	assert_true(_table.player(SLAYER).alive)
	assert_eq(_table.view(EMPATH).phase(), Phases.NIGHT)


func test_it_undo_26_st_13_rule_40_undoing_it_would_end_the_game() -> void:
	# The Poisoner becomes the Imp, so the old Imp can leave
	await _start()
	await _table.next_phase(Phases.NIGHT)
	await _wake(IMP)
	await _pick(IMP, IMP)
	await _leave(IMP)
	assert_eq(_table.view(EMPATH).winner(), Winners.NONE)

	var before := _everything()
	assert_eq(await _undo(), RefuseReasons.SOMEONE_LEFT)
	assert_eq(_everything(), before)
	assert_eq(_table.view(POISONER).role_id(), Roles.IMP)

	# The game really goes on
	await _table.next_phase(Phases.TALKS)
	assert_eq(await _undo(), OK)
	assert_eq(_table.view(EMPATH).phase(), Phases.DAWN)


func _leave(side: int) -> void:
	var id := _table.id(side)
	_table.sides[side].leave_room()
	await _table.until(func() -> bool: return GameManager.player_by_id(id).departed)
	await _table.settle()
