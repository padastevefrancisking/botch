extends GutTest
## IT-SCARLET: if 5 or more players are alive and the Demon dies, the Scarlet Woman (BotC) becomes
## the Demon. She comes before any other Minion when the Imp kills themselves.
## Seats: 0 Imp, 1 Poisoner, 2 Scarlet Woman, then Townsfolk. See [method _start].

var _players: Array[PlayerState]
var _imp: PlayerState
var _poisoner: PlayerState
var _scarlet: PlayerState


func after_each() -> void:
	GameManager.reset()


## Starts a night with [param living] players. The evil seats can be reversed, because players hear
## signals in seat order.
func _start(living: int, reverse_evil := false) -> void:
	var roles: Array[RoleDef] = [
		TestFixtures.role(Teams.Kind.DEMON, Roles.IMP, ImpAbility.new()),
		TestFixtures.role(Teams.Kind.MINION, Roles.POISONER, PoisonerAbility.new()),
		TestFixtures.role(Teams.Kind.MINION, Roles.SCARLET_WOMAN, ScarletWomanAbility.new()),
	]
	if reverse_evil:
		roles.reverse()
	for i in living - 3:
		roles.append(TestFixtures.role(Teams.Kind.TOWNSFOLK, StringName("ROLE_TEST_%d" % i)))

	_players = TestFixtures.start(roles)
	_imp = _players[2 if reverse_evil else 0]
	_poisoner = _players[1]
	_scarlet = _players[0 if reverse_evil else 2]
	GameManager.set_phase(Phases.NIGHT)


func _imp_kills_themselves() -> void:
	_imp.ability.act([_imp] as Array[PlayerState])


func _living_imps() -> Array[PlayerState]:
	return _players.filter(
		func(p: PlayerState) -> bool: return p.is_in_play() and p.role.id == Roles.IMP
	)


func test_it_scarlet_01_takes_over_however_the_imp_dies() -> void:
	for cause: StringName in [DeathCauses.EXECUTION, DeathCauses.SLAYER]:
		_start(5)
		GameManager.kill(_imp, null, cause)
		assert_eq(_living_imps(), [_scarlet] as Array[PlayerState], cause)
		assert_eq(GameManager.winner, Winners.NONE, cause)


func test_it_scarlet_02_four_alive_is_too_few() -> void:
	_start(4)
	GameManager.execute(_imp)
	assert_eq(_scarlet.role.id, Roles.SCARLET_WOMAN)
	assert_eq(GameManager.winner, Winners.GOOD)


func test_it_scarlet_03_dead_players_are_not_counted() -> void:
	_start(6)
	_players[4].alive = false
	_players[5].departed = true
	GameManager.execute(_imp)
	assert_eq(GameManager.winner, Winners.GOOD, "6 seats, but only 4 were alive")


func test_it_scarlet_04_dead_or_poisoned_she_does_not_take_over() -> void:
	_start(7)
	_scarlet.alive = false
	GameManager.execute(_imp)
	assert_eq(GameManager.winner, Winners.GOOD, "dead")

	_start(7)
	GameManager.add_status(_scarlet, Statuses.POISONED)
	GameManager.execute(_imp)
	assert_eq(GameManager.winner, Winners.GOOD, "poisoned")


func test_it_scarlet_05_poisoned_imp_still_passes_to_her() -> void:
	_start(5)
	GameManager.add_status(_imp, Statuses.POISONED)
	GameManager.execute(_imp)
	assert_eq(_living_imps(), [_scarlet] as Array[PlayerState])


func test_it_scarlet_06_comes_before_other_minions_when_the_imp_kills_themselves() -> void:
	for reverse_evil: bool in [false, true]:
		_start(5, reverse_evil)
		GameManager.storyteller = func(_options: Array, _reason: StringName) -> Variant:
			return _poisoner
		_imp_kills_themselves()
		assert_eq(_living_imps(), [_scarlet] as Array[PlayerState], "reversed: %s" % reverse_evil)


func test_it_scarlet_07_storyteller_chooses_when_she_does_not_take_over() -> void:
	_start(4)
	GameManager.storyteller = func(_options: Array, _reason: StringName) -> Variant:
		return _poisoner
	_imp_kills_themselves()
	assert_eq(_living_imps(), [_poisoner] as Array[PlayerState], "too few players")

	_start(5)
	GameManager.add_status(_scarlet, Statuses.POISONED)
	GameManager.storyteller = func(_options: Array, _reason: StringName) -> Variant: return _scarlet
	_imp_kills_themselves()
	assert_eq(_living_imps(), [_scarlet] as Array[PlayerState], "still a Minion they can pick")


func test_it_scarlet_08_good_wins_when_she_dies_as_the_imp() -> void:
	_start(7)
	GameManager.execute(_imp)
	GameManager.execute(_scarlet)
	assert_eq(GameManager.winner, Winners.GOOD)


func test_it_scarlet_09_rule_40_imp_leaves_before_their_turn() -> void:
	_start_second_night()
	GameManager.depart(_imp)
	assert_eq(_scarlet.role.id, Roles.IMP)
	assert_eq(_who_wakes().count(_scarlet), 1, "a quiet night would give the Imp away")
	_next_night()
	assert_eq(_who_wakes().count(_scarlet), 1)


func test_it_scarlet_09_rule_40_imp_leaves_when_their_turn_has_begun() -> void:
	for attacks_first: bool in [false, true]:
		_start_second_night()
		while GameManager.night.current != _imp:
			GameManager.night.wake_next()
		if attacks_first:
			GameManager.night.act([_players[5]] as Array[PlayerState])
			assert_false(_players[5].alive)
		GameManager.depart(_imp)
		assert_eq(_scarlet.role.id, Roles.IMP)
		assert_does_not_have(_who_wakes(), _scarlet, "only one attack each night")
		_next_night()
		assert_has(_who_wakes(), _scarlet)


func test_it_scarlet_09_rule_40_imp_leaves_on_the_first_night_or_by_day() -> void:
	for is_day: bool in [false, true]:
		_start(7)
		GameManager.start_night()
		if is_day:
			GameManager.end_night()
		GameManager.depart(_imp)
		if not is_day:
			assert_does_not_have(_who_wakes(), _scarlet, "no attacks on the first night")
			GameManager.end_night()
		GameManager.start_night()
		assert_has(_who_wakes(), _scarlet)


func _start_second_night() -> void:
	_start(7)
	GameManager.start_night()
	_next_night()


func _next_night() -> void:
	GameManager.end_night()
	GameManager.start_night()


## Everyone who wakes in the rest of the night, without choosing anyone.
func _who_wakes() -> Array[PlayerState]:
	var out: Array[PlayerState] = []
	GameManager.night.wake_next()
	while GameManager.night.current != null:
		out.append(GameManager.night.current)
		GameManager.night.wake_next()
	return out
