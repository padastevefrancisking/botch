extends GutTest
## IT-VIRGIN: the first time the Virgin (BotC) is nominated, a Townsfolk nominator is executed
## immediately. Seats: 0 Virgin, 1 Chef, 2 Washerwoman, 3 Butler, 4 Poisoner, 5 Imp,
## 6 Drunk (believes they're the Chef), 7 Spy (registers as the Chef), 8 Undertaker.

const TEAMS := {
	Roles.VIRGIN: Teams.Kind.TOWNSFOLK,
	Roles.CHEF: Teams.Kind.TOWNSFOLK,
	Roles.WASHERWOMAN: Teams.Kind.TOWNSFOLK,
	Roles.UNDERTAKER: Teams.Kind.TOWNSFOLK,
	Roles.BUTLER: Teams.Kind.OUTSIDER,
	Roles.DRUNK: Teams.Kind.OUTSIDER,
	Roles.POISONER: Teams.Kind.MINION,
	Roles.SPY: Teams.Kind.MINION,
	Roles.IMP: Teams.Kind.DEMON,
}

var _players: Array[PlayerState]


func before_each() -> void:
	watch_signals(EventBus)
	var roles: Array[RoleDef] = [
		_role(Roles.VIRGIN, VirginAbility.new()),
		_role(Roles.CHEF),
		_role(Roles.WASHERWOMAN),
		_role(Roles.BUTLER),
		_role(Roles.POISONER),
		_role(Roles.IMP),
		_role(Roles.DRUNK),
		_role(Roles.SPY, TestFixtures.register_as(_role(Roles.CHEF))),
		_role(Roles.UNDERTAKER, UndertakerAbility.new()),
	]
	_players = TestFixtures.start(roles)
	_players[6].shown_role = _role(Roles.CHEF)
	GameManager.set_phase(Phases.NOMINATIONS)


func after_each() -> void:
	GameManager.reset()


func _role(id: StringName, ability: Ability = null) -> RoleDef:
	return TestFixtures.role(TEAMS[id], id, ability)


func _nominate(nominator: int, nominee: int = 0) -> void:
	EventBus.player_nominated.emit(_players[nominee].id, _players[nominator].id)


func test_it_virgin_01_townsfolk_nominator_is_executed() -> void:
	_nominate(1)
	assert_false(_players[1].alive)
	assert_signal_emitted_with_parameters(EventBus, "player_executed", [&"p1"])
	assert_signal_emitted_with_parameters(EventBus, "player_died", [&"p1", DeathCauses.EXECUTION])
	assert_true(_players[0].alive, "the Virgin isn't the one executed")


func test_it_virgin_02_any_first_nomination_uses_the_ability() -> void:
	_nominate(4)
	assert_true(_players[4].alive, "a Minion nominator is safe")
	_nominate(1)
	assert_true(_players[1].alive, "only the first nomination counts")
	assert_signal_not_emitted(EventBus, "player_executed")


func test_it_virgin_03_poisoned_virgin_wastes_the_first_nomination() -> void:
	GameManager.add_status(_players[0], Statuses.POISONED)
	_nominate(1)
	assert_true(_players[1].alive, "the ability fails")

	GameManager.remove_status(_players[0], Statuses.POISONED)
	_nominate(2)
	assert_true(_players[2].alive, "and stays used up once healthy")


func test_it_virgin_04_dead_virgin_does_nothing() -> void:
	_players[0].alive = false
	_nominate(1)
	assert_true(_players[1].alive)


func test_it_virgin_05_drunk_nominator_is_safe() -> void:
	_nominate(6)
	assert_true(_players[6].alive, "the Drunk is really an Outsider")


func test_it_virgin_06_spy_registering_as_townsfolk_is_executed() -> void:
	_nominate(7)
	assert_false(_players[7].alive)


func test_it_virgin_07_virgin_nominating_themselves_is_executed() -> void:
	_nominate(0, 0)
	assert_false(_players[0].alive)


func test_it_virgin_08_nominating_someone_else_does_not_use_it() -> void:
	_nominate(1, 3)
	_nominate(2)
	assert_false(_players[2].alive, "the Virgin's first nomination is still to come")


func test_it_virgin_09_undertaker_learns_the_executed_nominator() -> void:
	_nominate(1)
	_players[8].ability.act([] as Array[PlayerState])
	var info := get_signal_parameters(EventBus, "info_told")[0] as IdentityInfo
	assert_eq(info.reveal.id(), Roles.CHEF)
