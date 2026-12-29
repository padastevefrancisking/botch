# gdlint:disable=max-public-methods
extends GutTest
## IT-REQ: what the host lets people do. Side 0 is the host and the Storyteller, and the players
## are 1 Imp, 2 Poisoner, 3 Monk, 4 Undertaker, 5 Slayer.

const HOST := OnlineTable.HOST
const IMP := 1
const POISONER := 2
const MONK := 3
const UNDERTAKER := 4
const SLAYER := 5
const ROLE_IDS := [Roles.IMP, Roles.POISONER, Roles.MONK, Roles.UNDERTAKER, Roles.SLAYER]

const OK := RefuseReasons.NONE
const NOT_ALLOWED := RefuseReasons.NOT_ALLOWED
const NOT_NOW := RefuseReasons.NOT_NOW
const BAD_REQUEST := RefuseReasons.BAD_REQUEST

var _table: OnlineTable


func before_each() -> void:
	_table = add_child_autofree(OnlineTable.new())
	await _table.open(5)
	await _table.start_game(ROLE_IDS)


func after_each() -> void:
	await _table.close()


func _target(side: int) -> Dictionary:
	return {"target": _table.id(side)}


func _targets(side: int) -> Dictionary:
	return {"targets": [_table.id(side)]}


func test_it_req_01_net_04_allowed_requests_happen_on_the_host() -> void:
	assert_eq(await _table.send(HOST, RequestKinds.WAKE_NEXT), OK)
	assert_eq(await _table.act(POISONER, RequestKinds.PICK, _targets(MONK)), OK)
	assert_true(_table.player(MONK).has_status(Statuses.POISONED))

	assert_eq(await _table.send(HOST, RequestKinds.NEXT_PHASE), OK)
	assert_eq(GameManager.phase, Phases.DAWN)
	watch_signals(EventBus)
	assert_eq(await _table.act(MONK, RequestKinds.CLAIM, _target(IMP)), OK)
	assert_signal_emitted_with_parameters(
		EventBus, "day_ability_claimed", [_table.id(MONK), _table.id(IMP)]
	)

	await _table.next_phase(Phases.NOMINATIONS)
	assert_eq(await _table.act(MONK, RequestKinds.NOMINATE, _target(IMP)), OK)
	for side: int in [MONK, UNDERTAKER, SLAYER, POISONER]:
		assert_eq(await _table.send(side, RequestKinds.RAISE_HAND), OK)
	assert_eq(await _table.send(POISONER, RequestKinds.LOWER_HAND), OK)
	assert_eq(await _table.send(HOST, RequestKinds.NEXT_PHASE), OK)
	assert_eq(GameManager.day.on_block, _table.player(IMP))
	assert_eq(GameManager.day.votes[0].final_count, 3)


func test_it_req_02_net_04_wrong_phase() -> void:
	# It's night, and nobody has been woken yet
	assert_eq(await _table.act(MONK, RequestKinds.NOMINATE, _target(IMP)), NOT_NOW)
	assert_eq(await _table.send(MONK, RequestKinds.RAISE_HAND), NOT_NOW)
	assert_eq(await _table.send(MONK, RequestKinds.LOWER_HAND), NOT_NOW)
	assert_eq(await _table.act(SLAYER, RequestKinds.CLAIM, _target(IMP)), NOT_NOW)
	assert_eq(await _table.send(HOST, RequestKinds.GIVE_INFO), NOT_NOW)
	assert_true(_table.player(IMP).alive)
	assert_eq(GameManager.day.votes.size(), 0)

	await _table.next_phase(Phases.NOMINATIONS)
	assert_eq(await _table.send(HOST, RequestKinds.WAKE_NEXT), NOT_NOW)
	assert_eq(await _table.send(HOST, RequestKinds.RANDOM_ROLES), NOT_NOW, "it's for the lobby")
	assert_eq(_table.player(IMP).role.id, Roles.IMP)


func test_it_req_03_net_04_pretending_to_be_someone_else() -> void:
	await _table.next_phase(Phases.NOMINATIONS)
	var data := _target(IMP)
	for key: String in ["member", "nominator", "sender", "peer_id"]:
		data[key] = _table.id(MONK)
	await _table.act(UNDERTAKER, RequestKinds.NOMINATE, data)
	assert_eq(GameManager.day.current.nominator, _table.player(UNDERTAKER))


func test_it_req_04_net_04_players_cannot_do_the_storytellers_work() -> void:
	var requests := {
		RequestKinds.NEXT_PHASE: {},
		RequestKinds.WAKE_NEXT: {},
		RequestKinds.GIVE_INFO: {},
		RequestKinds.PAUSE_TIMER: {"is_paused": true},
		RequestKinds.CHANGE_TIMER: {"seconds": 10},
		RequestKinds.RESTART_TIMER: {},
		RequestKinds.SET_PHASE_SECONDS: {"phase": Phases.TALKS, "seconds": 60},
		RequestKinds.DECLARE_WINNER: {"winner": Winners.EVIL},
		RequestKinds.START_GAME: {},
		RequestKinds.ASSIGN_ROLE: {"member": _table.id(IMP), "role": Roles.CHEF},
	}
	for kind: StringName in requests:
		assert_eq(await _table.send(IMP, kind, requests[kind]), NOT_ALLOWED, kind)
	assert_eq(GameManager.phase, Phases.FIRST_NIGHT)
	assert_eq(GameManager.winner, Winners.NONE)
	assert_false(GameManager.timer.paused)
	assert_eq(_table.host_room().phase_seconds, Phases.DEFAULT_SECONDS)


func test_it_req_05_net_04_hosting_gives_no_extra_power() -> void:
	# P5 becomes the Storyteller of a new room, and the host plays
	await _table.close()
	_table.queue_free()
	_table = add_child_autofree(OnlineTable.new())
	await _table.open(5)
	await _table.send(HOST, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(5)})
	await _table.send(5, RequestKinds.RANDOM_ROLES)
	assert_eq(await _table.send(5, RequestKinds.START_GAME), OK)
	await _table.confirm_all()

	assert_eq(await _table.send(HOST, RequestKinds.NEXT_PHASE), NOT_ALLOWED)
	assert_eq(await _table.send(5, RequestKinds.NEXT_PHASE), OK)
	assert_eq(GameManager.phase, Phases.DAWN)

	await _table.next_phase(Phases.NOMINATIONS)
	assert_eq(await _table.act(HOST, RequestKinds.NOMINATE, _target(1)), OK, "but they do play")


func test_it_req_06_net_05_only_players_play() -> void:
	var late := await _table.join("Late")
	await _table.next_phase(Phases.NOMINATIONS)
	assert_eq(await _table.act(late, RequestKinds.NOMINATE, _target(IMP)), NOT_ALLOWED)
	assert_eq(await _table.act(HOST, RequestKinds.NOMINATE, _target(IMP)), BAD_REQUEST, "for whom?")
	await _table.act(MONK, RequestKinds.NOMINATE, _target(IMP))
	assert_eq(await _table.send(late, RequestKinds.RAISE_HAND), NOT_ALLOWED)
	assert_eq(await _table.send(HOST, RequestKinds.RAISE_HAND), BAD_REQUEST)
	assert_eq(GameManager.day.current.hands.size(), 0)


func test_it_req_07_net_07_picking_while_asleep() -> void:
	var nobody_awake := await _table.act(MONK, RequestKinds.PICK, _targets(IMP))
	await _table.send(HOST, RequestKinds.WAKE_NEXT)
	assert_eq(GameManager.night.current, _table.player(POISONER))
	assert_eq(await _table.act(MONK, RequestKinds.PICK, _targets(IMP)), nobody_awake)
	assert_eq(await _table.act(MONK, RequestKinds.PICK), nobody_awake, "whatever they send")
	assert_eq(GameManager.night.current, _table.player(POISONER))


func test_it_req_08_net_04_nonsense() -> void:
	await _table.next_phase(Phases.NOMINATIONS)
	for data: Dictionary in [
		{}, {"target": &"nobody"}, {"target": 7}, {"target": null}, {"target": [_table.id(IMP)]}
	]:
		assert_eq(await _table.act(MONK, RequestKinds.NOMINATE, data), BAD_REQUEST, str(data))
	assert_eq(await _table.send(MONK, &"REQUEST_WIN"), BAD_REQUEST)
	assert_eq(await _table.send(HOST, RequestKinds.PAUSE_TIMER, {"is_paused": 1}), BAD_REQUEST)
	assert_eq(await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": &""}), BAD_REQUEST)
	for seconds: Variant in [0, NAN, INF, 1e9, "10"]:
		var data := {"seconds": seconds}
		assert_eq(await _table.send(HOST, RequestKinds.CHANGE_TIMER, data), BAD_REQUEST)

	# Straight to the host, past what request() allows
	for message: Array in [[7, {}], [RequestKinds.NOMINATE, "x"], [null, null]]:
		_table.sides[MONK]._receive_request.rpc_id(1, message[0], message[1])
		await _table.settle()
		assert_eq(_table.refusals.back()[2], BAD_REQUEST)
	assert_eq(GameManager.phase, Phases.NOMINATIONS)
	assert_eq(GameManager.day.votes.size(), 0)


func test_it_req_08_net_04_nonsense_picks() -> void:
	await _table.send(HOST, RequestKinds.WAKE_NEXT)
	var many := []
	many.resize(1000)
	many.fill(_table.id(MONK))
	for targets: Variant in [[], [&"nobody"], [null], _table.id(MONK), many]:
		var data := {"targets": targets}
		assert_eq(await _table.act(POISONER, RequestKinds.PICK, data), BAD_REQUEST)
	assert_eq(await _table.send(HOST, RequestKinds.GIVE_INFO), NOT_NOW, "they must pick")
	assert_eq(await _table.act(POISONER, RequestKinds.PICK, _targets(MONK)), OK)


func test_it_req_09_net_04_sent_twice() -> void:
	await _table.next_phase(Phases.NOMINATIONS)
	_table.sides[MONK].request(RequestKinds.NOMINATE, _target(IMP))
	assert_eq(await _table.act(MONK, RequestKinds.NOMINATE, _target(IMP)), RefuseReasons.WAITING)
	assert_eq(GameManager.day.votes.size(), 1)


func test_it_req_10_net_04_hand_raised_as_the_vote_closes() -> void:
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.act(MONK, RequestKinds.NOMINATE, _target(IMP))
	await _table.send(MONK, RequestKinds.RAISE_HAND)

	# Sent before the vote closes, but the host closes it before the message arrives
	_table.sides[SLAYER].request(RequestKinds.RAISE_HAND)
	assert_eq(await _table.send(HOST, RequestKinds.NEXT_PHASE), NOT_NOW, "the late hand's answer")
	assert_eq(GameManager.phase, Phases.NOMINATIONS)
	assert_eq(GameManager.day.votes[0].final_count, 1)


func test_it_req_11_net_04_not_in_the_room() -> void:
	# Connected, but the host never let them in
	var side := await _table.join("  ")
	watch_signals(EventBus)
	_table.sides[side]._receive_request.rpc_id(1, RequestKinds.NEXT_PHASE, {})
	await _table.settle()
	assert_signal_not_emitted(EventBus, "phase_changed")


func test_it_req_12_st_05_timer() -> void:
	await _table.next_phase(Phases.TALKS)
	await _table.send(HOST, RequestKinds.PAUSE_TIMER, {"is_paused": true})
	assert_true(GameManager.timer.paused)
	var before := GameManager.timer.time_left
	await _table.send(HOST, RequestKinds.CHANGE_TIMER, {"seconds": 60})
	assert_almost_eq(GameManager.timer.time_left, before + 60.0, 0.5)
	await _table.send(HOST, RequestKinds.RESTART_TIMER)
	assert_false(GameManager.timer.paused)
	assert_almost_eq(GameManager.timer.time_left, Phases.DEFAULT_SECONDS[GameManager.phase], 1.0)


func test_it_timer_01_rule_13_only_some_phases_have_one() -> void:
	var with_timer: Array[StringName] = [
		Phases.TALKS, Phases.DISCUSSION, Phases.NOMINATIONS, Phases.VOTING
	]
	assert_eq(Phases.DEFAULT_SECONDS.keys(), with_timer)

	await _table.next_phase(Phases.NOMINATIONS)
	await _table.vote(MONK, IMP, [])
	for phase: StringName in [Phases.DUSK, Phases.NIGHT, Phases.DAWN]:
		await _table.next_phase(phase)
		assert_false(_table.view(MONK).has_timer(), phase)
		assert_eq(_table.view(MONK).time_left(), 0.0, phase)
		assert_true(GameManager.timer.is_stopped(), phase)
		for kind: StringName in [
			RequestKinds.CHANGE_TIMER, RequestKinds.RESTART_TIMER, RequestKinds.PAUSE_TIMER
		]:
			var data := {"seconds": 10, "is_paused": true}
			assert_eq(await _table.send(HOST, kind, data), NOT_NOW, phase + kind)

	# Someone who returns gets the countdown again
	await _table.next_phase(Phases.TALKS)
	await _table.drop(MONK)
	await _table.bring_back(MONK)
	assert_true(_table.view(MONK).has_timer())
	assert_almost_eq(_table.view(MONK).time_left(), 300.0, 5.0)


func test_it_req_13_st_02_phase_length_mid_game() -> void:
	await _table.next_phase(Phases.TALKS)
	var before := GameManager.timer.time_left
	var data := {"phase": GameManager.phase, "seconds": 20}
	assert_eq(await _table.send(HOST, RequestKinds.SET_PHASE_SECONDS, data), OK)
	assert_almost_eq(GameManager.timer.time_left, before, 1.0, "this phase goes on as it was")
	await _table.send(HOST, RequestKinds.RESTART_TIMER)
	assert_almost_eq(GameManager.timer.time_left, 20.0, 1.0)

	# A phase that hasn't started yet
	data = {"phase": Phases.DISCUSSION, "seconds": 75.5}
	await _table.send(HOST, RequestKinds.SET_PHASE_SECONDS, data)
	await _table.send(HOST, RequestKinds.NEXT_PHASE)
	assert_almost_eq(_table.view(MONK).time_left(), 75.5, 1.0)
	assert_eq(_table.sides[MONK].room.phase_seconds[Phases.DISCUSSION], 75.5, "everyone knows")


func test_it_req_14_st_02_nonsense_phase_lengths() -> void:
	var too_long := Phases.MAX_SECONDS + 1.0
	for seconds: Variant in [null, "60", true, -5, 0, Phases.MIN_SECONDS - 1.0, too_long, NAN, INF]:
		var data := {"phase": Phases.TALKS, "seconds": seconds}
		assert_eq(await _table.send(HOST, RequestKinds.SET_PHASE_SECONDS, data), BAD_REQUEST)
	for phase: Variant in [null, 5, "", "PHASE_NAP", Phases.SETUP, Phases.NIGHT, Phases.GAME_OVER]:
		var data := {"phase": phase, "seconds": 60}
		assert_eq(await _table.send(HOST, RequestKinds.SET_PHASE_SECONDS, data), BAD_REQUEST)
	assert_eq(_table.host_room().phase_seconds, Phases.DEFAULT_SECONDS)

	for seconds: float in [Phases.MIN_SECONDS, Phases.MAX_SECONDS]:
		var data := {"phase": Phases.TALKS, "seconds": seconds}
		assert_eq(await _table.send(HOST, RequestKinds.SET_PHASE_SECONDS, data), OK)


func test_it_req_15_net_04_extra_data_changes_nothing() -> void:
	# What everyone reads while it waits must be what happens once it's confirmed
	await _table.next_phase(Phases.NOMINATIONS)
	for kind: StringName in [RequestKinds.NOMINATE, RequestKinds.CLAIM]:
		for targets: Variant in [[_table.id(SLAYER)], [], "x", 7, null]:
			var data := _target(IMP)
			data["targets"] = targets
			assert_eq(await _table.send(MONK, kind, data), OK)
			for side: int in [HOST, UNDERTAKER]:
				var shown: Array = _table.view(side).waiting()["targets"]
				assert_eq(shown, [_table.id(IMP)], "%s with %s" % [kind, targets])
			await _table.send_back()


func test_it_req_16_st_13_hands_after_the_game() -> void:
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.act(MONK, RequestKinds.NOMINATE, _target(IMP))
	await _table.send(MONK, RequestKinds.RAISE_HAND)
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.GOOD})
	assert_eq(await _table.send(SLAYER, RequestKinds.RAISE_HAND), NOT_NOW)
	assert_eq(await _table.send(MONK, RequestKinds.LOWER_HAND), NOT_NOW)

	await _table.send(HOST, RequestKinds.UNDO)
	assert_eq(_table.view(IMP).vote()["hands"], [_table.id(MONK)], "as it was")


func test_it_req_17_net_04_the_same_hand_again() -> void:
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.act(MONK, RequestKinds.NOMINATE, _target(IMP))
	assert_eq(await _table.send(MONK, RequestKinds.LOWER_HAND), NOT_NOW, "it isn't up")
	assert_eq(await _table.send(MONK, RequestKinds.RAISE_HAND), OK)
	var actions := _table.sides[HOST]._requests.history._actions
	var before := actions.size()
	for i in 3:
		assert_eq(await _table.send(MONK, RequestKinds.RAISE_HAND), NOT_NOW, "already up")
	assert_eq(actions.size(), before, "nothing to play again")
	assert_eq(await _table.send(MONK, RequestKinds.LOWER_HAND), OK)
	assert_eq(_table.view(IMP).vote()["hands"], [])


func test_it_req_18_net_04_up_and_down_again_and_again() -> void:
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.act(MONK, RequestKinds.NOMINATE, _target(IMP))
	await _table.send(SLAYER, RequestKinds.RAISE_HAND)
	await _table.send(MONK, RequestKinds.RAISE_HAND)
	var actions := _table.sides[HOST]._requests.history._actions
	var before := actions.size()
	for i in 3:
		assert_eq(await _table.send(MONK, RequestKinds.LOWER_HAND), OK)
		assert_eq(await _table.send(MONK, RequestKinds.RAISE_HAND), OK)
	assert_eq(actions.size(), before, "only the last one is kept")

	# Undoing something else plays it all again
	await _table.act(UNDERTAKER, RequestKinds.CLAIM, _target(MONK))
	await _table.send(HOST, RequestKinds.UNDO)
	assert_eq(_table.view(IMP).vote()["hands"], [_table.id(SLAYER), _table.id(MONK)])


func test_it_req_19_net_04_nonsense_with_the_storytellers_own_step() -> void:
	await _table.vote(MONK, IMP, [MONK, UNDERTAKER, SLAYER])
	for nonsense: Dictionary in [{"targets": 5}, {"target": [7]}, {"targets": [null]}]:
		assert_eq(await _table.send(HOST, RequestKinds.NEXT_PHASE, nonsense), OK)
		var question := _table.view(HOST).question()
		assert_eq(question["winner"], Winners.GOOD)
		assert_eq(question["action"]["targets"], [], str(nonsense))
		await _table.send_back()


func test_it_req_20_net_04_a_hand_for_the_vote_before() -> void:
	await _table.vote(MONK, POISONER, [])
	await _table.act(UNDERTAKER, RequestKinds.NOMINATE, _target(IMP))
	var before := {"nominee": _table.id(POISONER)}
	var now := {"nominee": _table.id(IMP)}
	assert_eq(await _table.send(SLAYER, RequestKinds.RAISE_HAND, before), NOT_NOW)
	assert_eq(await _table.send(SLAYER, RequestKinds.RAISE_HAND, {"nominee": [7]}), NOT_NOW)
	assert_eq(_table.view(IMP).vote()["hands"], [])

	assert_eq(await _table.send(SLAYER, RequestKinds.RAISE_HAND, now), OK)
	assert_eq(await _table.send(SLAYER, RequestKinds.LOWER_HAND, before), NOT_NOW)
	assert_eq(_table.view(IMP).vote()["hands"], [_table.id(SLAYER)])

	# Undoing something else plays it all again
	await _table.act(MONK, RequestKinds.CLAIM, _target(UNDERTAKER))
	await _table.send(HOST, RequestKinds.UNDO)
	assert_eq(_table.view(IMP).vote()["hands"], [_table.id(SLAYER)])
	assert_eq(await _table.send(SLAYER, RequestKinds.LOWER_HAND, now), OK)
