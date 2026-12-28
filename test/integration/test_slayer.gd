extends GutTest
## IT-SLAYER: once per game, by day, the Slayer (BotC) picks a player; if they're the Demon, they
## die. Seats: 0 Slayer, 1 Chef, 2 Poisoner, 3 Imp, 4 Recluse (registers as the Imp).

const TEAMS := {
	Roles.SLAYER: Teams.Kind.TOWNSFOLK,
	Roles.CHEF: Teams.Kind.TOWNSFOLK,
	Roles.RECLUSE: Teams.Kind.OUTSIDER,
	Roles.POISONER: Teams.Kind.MINION,
	Roles.IMP: Teams.Kind.DEMON,
}

var _players: Array[PlayerState]


func before_each() -> void:
	watch_signals(EventBus)
	var roles: Array[RoleDef] = [
		_role(Roles.SLAYER, SlayerAbility.new()),
		_role(Roles.CHEF),
		_role(Roles.POISONER),
		_role(Roles.IMP),
		_role(Roles.RECLUSE, TestFixtures.register_as(_role(Roles.IMP))),
	]
	_players = TestFixtures.start(roles)
	GameManager.set_phase(Phases.DISCUSSION)


func after_each() -> void:
	GameManager.reset()


func _role(id: StringName, ability: Ability = null) -> RoleDef:
	return TestFixtures.role(TEAMS[id], id, ability)


func _shoot(seat: int) -> void:
	_players[0].ability.act([_players[seat]] as Array[PlayerState])


func test_it_slayer_01_shooting_the_demon_kills_them() -> void:
	_shoot(3)
	assert_false(_players[3].alive)
	assert_signal_emitted_with_parameters(EventBus, "player_died", [&"p3", DeathCauses.SLAYER])


func test_it_slayer_02_one_shot_per_game() -> void:
	_shoot(1)
	_shoot(3)
	assert_true(_players[3].alive, "the miss on the Chef spent the shot")


func test_it_slayer_03_poisoned_slayer_wastes_the_shot() -> void:
	GameManager.add_status(_players[0], Statuses.POISONED)
	_shoot(3)
	assert_true(_players[3].alive, "the shot fails")

	GameManager.remove_status(_players[0], Statuses.POISONED)
	_shoot(3)
	assert_true(_players[3].alive, "and is gone once healthy")


func test_it_slayer_04_shooting_at_night_does_nothing_and_keeps_the_shot() -> void:
	GameManager.set_phase(Phases.NIGHT)
	_shoot(3)
	assert_true(_players[3].alive)

	GameManager.set_phase(Phases.DISCUSSION)
	_shoot(3)
	assert_false(_players[3].alive, "the shot is still there by day")


func test_it_slayer_05_recluse_registering_as_the_demon_dies() -> void:
	_shoot(4)
	assert_false(_players[4].alive)


func test_it_slayer_06_a_minion_is_not_the_demon() -> void:
	_shoot(2)
	assert_true(_players[2].alive)
	assert_signal_not_emitted(EventBus, "player_died")


func test_it_slayer_07_monk_protection_does_not_stop_the_slayer() -> void:
	GameManager.add_status(_players[3], Statuses.PROTECTED)
	_shoot(3)
	assert_false(_players[3].alive, "the Monk only stops the Demon")
