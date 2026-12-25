extends GutTest
## E2E-GAME: whole games from setup to the win, with the real role files.
## Seats: 0 Imp, 1 Poisoner, 2 Monk, 3 Undertaker, 4 Chef.

const IMP := 0
const POISONER := 1
const MONK := 2
const UNDERTAKER := 3
const CHEF := 4

var _players: Array[PlayerState]


func before_each() -> void:
	watch_signals(EventBus)
	var game_setup := GameSetup.new()
	var ids := [Roles.IMP, Roles.POISONER, Roles.MONK, Roles.UNDERTAKER, Roles.CHEF]
	for i in ids.size():
		var seat := Seat.new(StringName("p%d" % i), "P%d" % i)
		game_setup.add_seat(seat)
		game_setup.assign(seat, RoleDef.load_by_id(ids[i]))

	assert_true(game_setup.can_start())
	GameManager.start_from(game_setup)
	_players = GameManager.players
	GameManager.next_phase()


func after_each() -> void:
	GameManager.reset()


## Plays the night, then moves on to nominations. [param picks] is the seat each role picks, by
## seat. Returns who woke, in order.
func _play_night(picks: Dictionary) -> Array:
	var woken := []
	GameManager.night.wake_next()
	while GameManager.night.current != null:
		var seat := GameManager.night.current.seat_no
		var targets: Array[PlayerState] = []
		if picks.has(seat):
			targets.append(_players[picks[seat]])
		woken.append(seat)
		GameManager.night.act(targets)
		GameManager.night.wake_next()

	while Phases.is_night(GameManager.phase) or GameManager.phase == Phases.DAWN:
		GameManager.next_phase()
	while GameManager.phase in [Phases.TALKS, Phases.DISCUSSION]:
		GameManager.next_phase()
	return woken


func _execute(nominator: int, nominee: int, voters: Array) -> void:
	GameManager.day.nominate(_players[nominator], _players[nominee])
	for seat: int in voters:
		GameManager.day.raise_hand(_players[seat])
	GameManager.next_phase()
	GameManager.next_phase()


func test_e2e_game_01_rule_26_rule_30_good_wins_by_execution() -> void:
	assert_eq(_play_night({POISONER: CHEF}), [POISONER, CHEF])
	_execute(MONK, IMP, [MONK, UNDERTAKER, CHEF])
	assert_signal_emitted_with_parameters(EventBus, "game_over", [Winners.GOOD])
	assert_eq(GameManager.phase, Phases.GAME_OVER)


func test_e2e_game_02_rule_31_evil_wins_on_the_third_night() -> void:
	_play_night({POISONER: MONK})
	_execute(IMP, CHEF, [IMP, POISONER, MONK])
	GameManager.next_phase()
	assert_eq(GameManager.phase, Phases.DUSK)
	GameManager.next_phase()

	# The Monk is poisoned, so the Undertaker dies before learning about the Chef
	var picks := {POISONER: MONK, MONK: UNDERTAKER, IMP: UNDERTAKER}
	assert_eq(_play_night(picks), [POISONER, MONK, IMP])

	# 2 votes are needed with 3 alive. The Chef's last vote makes 1, so nobody is executed
	_execute(MONK, IMP, [CHEF])
	assert_eq(GameManager.phase, Phases.DUSK)
	assert_false(_players[CHEF].has_ghost_vote)
	GameManager.next_phase()

	_play_night({POISONER: UNDERTAKER, MONK: POISONER, IMP: MONK})
	assert_signal_emitted_with_parameters(EventBus, "game_over", [Winners.EVIL])
	assert_eq(GameManager.phase, Phases.GAME_OVER)
	assert_eq([GameManager.night_number, GameManager.days.size()], [3, 2])
