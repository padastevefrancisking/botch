extends GutTest
## IT-DEPART: a player leaving mid-game (RULE-40).
## Seats: 0 Imp, 1 Scarlet Woman, 2 Poisoner, 3 Saint, 4 Undertaker, 5 Ravenkeeper, 6 Chef.

const IMP := 0
const SCARLET_WOMAN := 1
const POISONER := 2
const SAINT := 3
const UNDERTAKER := 4
const RAVENKEEPER := 5
const CHEF := 6

var _players: Array[PlayerState]


func before_each() -> void:
	_players = (
		TroubleBrewing
		. start(
			[
				Roles.IMP,
				Roles.SCARLET_WOMAN,
				Roles.POISONER,
				Roles.SAINT,
				Roles.UNDERTAKER,
				Roles.RAVENKEEPER,
				Roles.CHEF,
			]
		)
	)
	GameManager.set_phase(Phases.NIGHT)


func after_each() -> void:
	GameManager.reset()


func _depart(seat: int) -> void:
	GameManager.depart(_players[seat])


func _kill(seats: Array) -> void:
	for seat: int in seats:
		_players[seat].alive = false


func test_it_depart_01_rule_40_demon_leaving_wins_for_good_at_once() -> void:
	_kill([SCARLET_WOMAN])
	_depart(IMP)
	assert_eq(GameManager.winner, Winners.GOOD)


func test_it_depart_02_poisoner_leaving_ends_the_poison() -> void:
	_players[POISONER].ability.act([_players[CHEF]] as Array[PlayerState])
	_depart(POISONER)
	assert_false(_players[CHEF].has_status(Statuses.POISONED))


func test_it_depart_03_leaving_is_not_a_death() -> void:
	watch_signals(EventBus)
	for seat in [SAINT, RAVENKEEPER]:
		_depart(seat)
	assert_signal_not_emitted(EventBus, "player_died")
	assert_eq(GameManager.winner, Winners.NONE, "the Saint wasn't executed")
	assert_eq(NightOrder.wake_list(_players, false), [_players[POISONER], _players[IMP]])


func test_it_depart_04_rule_40_scarlet_woman_takes_over_from_a_leaving_demon() -> void:
	_kill([SAINT, CHEF])
	_depart(IMP)
	assert_eq(_players[SCARLET_WOMAN].role.id, Roles.IMP)
	assert_eq(_players[POISONER].role.id, Roles.POISONER)
	assert_eq(GameManager.winner, Winners.NONE)


func test_it_depart_05_rule_40_scarlet_woman_needs_five_alive() -> void:
	_kill([SAINT, CHEF, RAVENKEEPER])
	_depart(IMP)
	assert_eq(_players[SCARLET_WOMAN].role.id, Roles.SCARLET_WOMAN)
	assert_eq(GameManager.winner, Winners.GOOD)


func test_it_depart_06_rule_40_other_minions_do_not_take_over() -> void:
	_kill([SCARLET_WOMAN])
	_depart(IMP)
	assert_eq(_players[POISONER].role.id, Roles.POISONER)


func test_it_depart_07_dead_imp_leaving_does_not_make_a_second_one() -> void:
	GameManager.add_status(_players[SCARLET_WOMAN], Statuses.POISONED)
	TroubleBrewing.answer({ChoiceReasons.IMP_STARPASS: [_players[POISONER]]})
	GameManager.kill(_players[IMP], _players[IMP], DeathCauses.DEMON)
	assert_eq(_players[POISONER].role.id, Roles.IMP)

	GameManager.remove_status(_players[SCARLET_WOMAN], Statuses.POISONED)
	_depart(IMP)
	assert_eq(_players[SCARLET_WOMAN].role.id, Roles.SCARLET_WOMAN)


func test_it_depart_08_rule_31_leaving_can_win_for_evil() -> void:
	_kill([SCARLET_WOMAN, POISONER, SAINT, UNDERTAKER])
	_depart(CHEF)
	assert_eq(GameManager.winner, Winners.EVIL, "only the Imp and the Ravenkeeper are left")


func test_it_depart_09_leaving_after_the_game_changes_nothing() -> void:
	GameManager.end_game(Winners.EVIL)
	watch_signals(EventBus)
	_depart(IMP)
	assert_signal_not_emitted(EventBus, "info_told", "nobody is told they're the Imp")
	assert_eq(GameManager.winner, Winners.EVIL)


func test_it_depart_10_player_on_the_block_leaves() -> void:
	GameManager.set_phase(Phases.NOMINATIONS)
	GameManager.day.on_block = _players[SAINT]
	_depart(SAINT)
	GameManager.day.end()
	assert_null(GameManager.day.executed)
	assert_eq(GameManager.winner, Winners.NONE)


func test_it_depart_11_player_leaves_while_awake() -> void:
	GameManager.night_number = 1
	GameManager.start_night()
	GameManager.night.wake_next()
	assert_eq(GameManager.night.current, _players[POISONER])
	_depart(POISONER)
	GameManager.night.act([_players[CHEF]] as Array[PlayerState])
	assert_false(_players[CHEF].has_status(Statuses.POISONED))
	GameManager.night.wake_next()
	assert_eq(GameManager.night.current, _players[IMP], "the night goes on")


func test_it_depart_12_rule_40_the_monks_protection_ends() -> void:
	const MONK := 1
	const TARGET := 2
	for monk_leaves: bool in [false, true]:
		_players = TroubleBrewing.start(
			[Roles.IMP, Roles.MONK, Roles.CHEF, Roles.EMPATH, Roles.SAINT]
		)
		GameManager.set_phase(Phases.NIGHT)
		_players[MONK].ability.act([_players[TARGET]] as Array[PlayerState])
		if monk_leaves:
			_depart(MONK)
		_players[IMP].ability.act([_players[TARGET]] as Array[PlayerState])
		assert_eq(_players[TARGET].alive, not monk_leaves, "the Monk left: %s" % monk_leaves)
