extends GutTest
## IT-DUSK: the walk home between the day and the night (RULE-16). Seats: 0 Imp, 1 Poisoner, 2 Monk,
## 3 Saint, 4 Chef, 5 Slayer. The Mayor and the Scarlet Woman get games of their own.

const IMP := 0
const POISONER := 1
const MONK := 2
const CHEF := 4
const SLAYER := 5

var _players: Array[PlayerState]


func before_each() -> void:
	_start([Roles.IMP, Roles.POISONER, Roles.MONK, Roles.SAINT, Roles.CHEF, Roles.SLAYER])


func after_each() -> void:
	GameManager.reset()


func _start(role_ids: Array[StringName]) -> void:
	_players = TroubleBrewing.start(role_ids)


## Moves on until the game reaches [param phase].
func _go_to(phase: StringName) -> void:
	for i in 10:
		if GameManager.phase == phase:
			return
		GameManager.next_phase()
	fail_test("never reached %s" % phase)


## Closes the day with [param seat] on the block, nominated by [param nominator].
func _execute(nominator: int, seat: int) -> void:
	_go_to(Phases.NOMINATIONS)
	GameManager.day.nominate(_players[nominator], _players[seat])
	for p in _players:
		GameManager.day.raise_hand(p)
	GameManager.next_phase()
	GameManager.next_phase()


func test_it_dusk_01_rule_16_after_every_day() -> void:
	_go_to(Phases.NOMINATIONS)
	GameManager.next_phase()
	assert_eq(GameManager.phase, Phases.DUSK, "without an execution")
	assert_eq(GameManager.night_number, 1)
	assert_true(GameManager.timer.is_stopped(), "no timer while people walk home")
	GameManager.next_phase()
	assert_eq(GameManager.phase, Phases.NIGHT)
	assert_eq(GameManager.night_number, 2)

	_execute(CHEF, MONK)
	assert_eq(GameManager.phase, Phases.EXECUTION)
	GameManager.next_phase()
	assert_eq(GameManager.phase, Phases.DUSK)
	GameManager.next_phase()
	assert_eq(GameManager.phase, Phases.NIGHT)


func test_it_dusk_02_rule_16_not_after_the_end() -> void:
	watch_signals(EventBus)
	_execute(CHEF, IMP)
	GameManager.next_phase()
	assert_eq(GameManager.winner, Winners.GOOD)
	assert_eq(GameManager.phase, Phases.GAME_OVER)

	# With 3 alive and nobody executed, the Mayor wins as the day ends
	_start([Roles.IMP, Roles.POISONER, Roles.MAYOR, Roles.MONK, Roles.CHEF])
	_go_to(Phases.NOMINATIONS)
	for seat: int in [3, 4]:
		_players[seat].alive = false
	GameManager.next_phase()
	assert_eq(GameManager.winner, Winners.GOOD)
	assert_eq(GameManager.phase, Phases.GAME_OVER)
	for i in get_signal_emit_count(EventBus, "phase_changed"):
		assert_ne(get_signal_parameters(EventBus, "phase_changed", i), [Phases.DUSK])


func test_it_dusk_03_rule_16_the_day_is_over() -> void:
	_go_to(Phases.DUSK)
	assert_false(GameManager.day.can_nominate(_players[CHEF], _players[MONK]))
	assert_false(GameManager.day.can_vote(_players[CHEF]))
	assert_false(GameManager.can_claim_day_ability(_players[SLAYER], _players[IMP]))

	watch_signals(EventBus)
	GameManager.day.nominate(_players[CHEF], _players[MONK])
	GameManager.claim_day_ability(_players[SLAYER], _players[IMP])
	assert_signal_not_emitted(EventBus, "player_nominated")
	assert_signal_not_emitted(EventBus, "day_ability_claimed")
	assert_true(_players[IMP].alive)

	_go_to(Phases.TALKS)
	GameManager.claim_day_ability(_players[SLAYER], _players[IMP])
	assert_false(_players[IMP].alive, "the shot wasn't spent")


func test_it_dusk_04_rule_16_poison_lasts_until_the_night() -> void:
	_go_to(Phases.FIRST_NIGHT)
	GameManager.night.wake_next()
	GameManager.night.act([_players[CHEF]] as Array[PlayerState])
	_go_to(Phases.DUSK)
	assert_true(_players[CHEF].has_status(Statuses.POISONED))
	GameManager.next_phase()
	assert_false(_players[CHEF].has_status(Statuses.POISONED))


func test_it_dusk_05_rule_16_rule_40_the_demon_leaves() -> void:
	_go_to(Phases.DUSK)
	GameManager.depart(_players[IMP])
	assert_eq(GameManager.winner, Winners.GOOD)
	GameManager.next_phase()
	assert_eq(GameManager.phase, Phases.GAME_OVER, "no night after that")

	_start([Roles.IMP, Roles.SCARLET_WOMAN, Roles.MONK, Roles.SAINT, Roles.CHEF, Roles.SLAYER])
	_go_to(Phases.DUSK)
	GameManager.depart(_players[IMP])
	assert_eq(GameManager.winner, Winners.NONE)
	assert_eq(_players[1].role.id, Roles.IMP)
	GameManager.next_phase()
	assert_eq(GameManager.phase, Phases.NIGHT)
