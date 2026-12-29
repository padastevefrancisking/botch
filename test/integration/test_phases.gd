extends GutTest
## IT-PHASE: the Storyteller moving the game through its phases, and the phase timer (RULE-13).
## Seats: 0 Imp, 1 Poisoner, 2 Virgin, 3 Saint, 4 Chef, 5 Monk, 6 Empath.

const IMP := 0
const POISONER := 1
const VIRGIN := 2
const SAINT := 3
const CHEF := 4
const MONK := 5
const EMPATH := 6

var _players: Array[PlayerState]
var _phases: Array[StringName]
var _announced: Array


func before_each() -> void:
	_players = (
		TroubleBrewing
		. start(
			[
				Roles.IMP,
				Roles.POISONER,
				Roles.VIRGIN,
				Roles.SAINT,
				Roles.CHEF,
				Roles.MONK,
				Roles.EMPATH,
			]
		)
	)
	_phases = []
	_announced = []
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.night_deaths_announced.connect(_on_night_deaths_announced)


func after_each() -> void:
	EventBus.phase_changed.disconnect(_on_phase_changed)
	EventBus.night_deaths_announced.disconnect(_on_night_deaths_announced)
	GameManager.reset()
	GameManager.timer.durations = Phases.DEFAULT_SECONDS.duplicate()


func _on_phase_changed(phase: StringName) -> void:
	_phases.append(phase)


func _on_night_deaths_announced(ids: Array[StringName]) -> void:
	_announced.append(ids)


## Moves on until the game reaches [param phase].
func _go_to(phase: StringName) -> void:
	for i in 10:
		if GameManager.phase == phase:
			return
		GameManager.next_phase()
	fail_test("never reached %s" % phase)


## Puts [param seat] on the block, nominated by the Chef, with everyone's vote.
func _put_on_block(seat: int) -> void:
	_go_to(Phases.NOMINATIONS)
	GameManager.day.nominate(_players[CHEF], _players[seat])
	for p in _players:
		GameManager.day.raise_hand(p)
	GameManager.next_phase()
	assert_eq(GameManager.day.on_block, _players[seat])


func test_it_phase_01_day_without_an_execution_goes_straight_to_dusk() -> void:
	for i in 8:
		GameManager.next_phase()
	var expected: Array[StringName] = [
		Phases.FIRST_NIGHT,
		Phases.DAWN,
		Phases.TALKS,
		Phases.DISCUSSION,
		Phases.NOMINATIONS,
		Phases.DUSK,
		Phases.NIGHT,
		Phases.DAWN,
	]
	assert_eq(_phases, expected)


func test_it_phase_02_rule_26_closing_the_day_executes_the_block() -> void:
	_put_on_block(MONK)
	GameManager.next_phase()
	assert_eq(GameManager.phase, Phases.EXECUTION)
	assert_false(_players[MONK].alive)
	GameManager.next_phase()
	assert_eq(GameManager.phase, Phases.DUSK)


func test_it_phase_03_moving_on_during_a_vote_counts_it() -> void:
	_go_to(Phases.NOMINATIONS)
	GameManager.day.nominate(_players[CHEF], _players[MONK])
	GameManager.day.raise_hand(_players[CHEF])
	GameManager.next_phase()
	assert_eq(GameManager.phase, Phases.NOMINATIONS, "others may still be nominated")
	assert_eq(GameManager.day.votes[0].final_count, 1)


func test_it_phase_04_night_ends_while_someone_is_awake() -> void:
	_go_to(Phases.FIRST_NIGHT)
	GameManager.night.wake_next()
	assert_eq(GameManager.night.current, _players[POISONER])
	GameManager.next_phase()
	GameManager.night.act([_players[CHEF]] as Array[PlayerState])
	assert_false(_players[CHEF].has_status(Statuses.POISONED), "too late to pick")


func test_it_phase_05_rule_12_night_deaths_are_announced_at_dawn() -> void:
	_go_to(Phases.DAWN)
	_put_on_block(MONK)
	GameManager.next_phase()
	assert_eq(GameManager.night.deaths, [], "an execution isn't a night death")
	_go_to(Phases.NIGHT)
	GameManager.kill(_players[EMPATH], _players[IMP], DeathCauses.DEMON)
	assert_eq(_announced, [[]], "nobody died on the first night, and tonight isn't over")
	GameManager.next_phase()
	assert_eq(_announced, [[], [&"p6"]], "not the Monk, who was executed")


func test_it_phase_06_virgin_execution_ends_the_day_without_another() -> void:
	_put_on_block(MONK)
	GameManager.day.nominate(_players[EMPATH], _players[VIRGIN])
	assert_eq(GameManager.day.executed, _players[EMPATH])
	GameManager.next_phase()
	assert_eq(GameManager.phase, Phases.DUSK)
	assert_true(_players[MONK].alive)


func test_it_phase_07_rule_40_player_on_the_block_leaves() -> void:
	_put_on_block(MONK)
	GameManager.depart(_players[MONK])
	GameManager.next_phase()
	assert_eq(GameManager.phase, Phases.DUSK, "there's nobody to execute")
	assert_does_not_have(_phases, Phases.EXECUTION)


func test_it_phase_08_execution_that_ends_the_game_does_not_start_a_night() -> void:
	_put_on_block(SAINT)
	GameManager.next_phase()
	GameManager.next_phase()
	assert_eq(GameManager.winner, Winners.EVIL)
	assert_eq(GameManager.phase, Phases.GAME_OVER)


func test_it_phase_09_rule_41_storyteller_ends_the_game_at_night() -> void:
	_go_to(Phases.NOMINATIONS)
	_go_to(Phases.NIGHT)
	GameManager.night.wake_next()
	GameManager.night.act([_players[CHEF]] as Array[PlayerState])
	GameManager.night.wake_next()
	GameManager.night.act([_players[CHEF]] as Array[PlayerState])
	GameManager.night.wake_next()
	assert_eq(GameManager.night.current, _players[IMP])

	GameManager.end_game(Winners.GOOD)
	GameManager.night.act([_players[EMPATH]] as Array[PlayerState])
	GameManager.next_phase()
	assert_true(_players[EMPATH].alive)
	assert_eq(GameManager.phase, Phases.GAME_OVER)
	assert_true(GameManager.timer.is_stopped())


func test_it_phase_10_new_night_and_day_are_ready_when_announced() -> void:
	# The screens read them as soon as they hear the phase changed
	var seen := []
	var listener := func(phase: StringName) -> void:
		if phase == Phases.NIGHT:
			seen.append(GameManager.night)
		elif phase == Phases.DAWN:
			seen.append(GameManager.day)
	_go_to(Phases.NOMINATIONS)
	_go_to(Phases.DUSK)
	EventBus.phase_changed.connect(listener)
	GameManager.next_phase()
	GameManager.next_phase()
	EventBus.phase_changed.disconnect(listener)
	assert_eq(seen, [GameManager.night, GameManager.day])


func test_it_phase_11_rule_13_time_running_out_does_not_move_on() -> void:
	watch_signals(EventBus)
	GameManager.timer.durations[Phases.TALKS] = 0.05
	_go_to(Phases.TALKS)
	await wait_for_signal(EventBus.time_up, 2.0)
	assert_signal_emit_count(EventBus, "time_up", 1)
	assert_eq(GameManager.phase, Phases.TALKS)

	GameManager.timer.change(20.0)
	assert_almost_eq(GameManager.timer.time_left, 20.0, 1.0, "more time after it ran out")


func test_it_phase_12_pause_does_not_carry_over() -> void:
	_go_to(Phases.TALKS)
	GameManager.timer.paused = true
	GameManager.timer.change(20.0)
	assert_true(GameManager.timer.paused, "more time doesn't unpause it")
	GameManager.next_phase()
	assert_false(GameManager.timer.paused)
	assert_almost_eq(GameManager.timer.time_left, Phases.DEFAULT_SECONDS[Phases.DISCUSSION], 1.0)


func test_it_phase_13_new_game_stops_the_timer() -> void:
	_go_to(Phases.TALKS)
	assert_false(GameManager.timer.is_stopped())
	GameManager.reset()
	assert_true(GameManager.timer.is_stopped())
