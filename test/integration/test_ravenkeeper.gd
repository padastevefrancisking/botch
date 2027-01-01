extends GutTest
## IT-RAVEN: the Ravenkeeper (BotC) wakes on the night they die to choose a player and learn their
## character. Seats: 0 Ravenkeeper, 1 Chef, 2 Poisoner, 3 Imp.

const TEAMS := {
	Roles.RAVENKEEPER: Teams.Kind.TOWNSFOLK,
	Roles.CHEF: Teams.Kind.TOWNSFOLK,
	Roles.POISONER: Teams.Kind.MINION,
	Roles.IMP: Teams.Kind.DEMON,
}

var _players: Array[PlayerState]


func before_each() -> void:
	watch_signals(EventBus)
	var roles: Array[RoleDef] = [
		_role(Roles.RAVENKEEPER, RavenkeeperAbility.new()),
		_role(Roles.CHEF),
		_role(Roles.POISONER),
		_role(Roles.IMP),
	]
	_players = TestFixtures.start(roles)


func after_each() -> void:
	GameManager.reset()


func _role(id: StringName, ability: Ability = null) -> RoleDef:
	return TestFixtures.role(TEAMS[id], id, ability)


func _imp_kills_the_ravenkeeper_tonight() -> void:
	GameManager.set_phase(Phases.NIGHT)
	GameManager.kill(_players[0], _players[3], DeathCauses.DEMON)


## The Ravenkeeper picks [param seat]. Returns what they were told, or null if nothing.
func _pick(seat: int) -> IdentityInfo:
	var before: int = get_signal_emit_count(EventBus, "info_told")
	_players[0].ability.act([_players[seat]] as Array[PlayerState])
	if get_signal_emit_count(EventBus, "info_told") == before:
		return null
	return get_signal_parameters(EventBus, "info_told")[0] as IdentityInfo


func _learned(info: IdentityInfo) -> StringName:
	return info.reveal.id() if info != null else &""


func test_it_raven_01_killed_at_night_wakes_and_learns_a_character() -> void:
	_imp_kills_the_ravenkeeper_tonight()
	assert_true(GameManager.can_act(_players[0]), "dead, but this is their night")
	assert_eq(_learned(_pick(3)), Roles.IMP)


func test_it_raven_02_executed_by_day_never_wakes() -> void:
	GameManager.set_phase(Phases.EXECUTION)
	GameManager.execute(_players[0])
	assert_false(GameManager.can_act(_players[0]))


func test_it_raven_03_living_ravenkeeper_learns_nothing() -> void:
	GameManager.set_phase(Phases.NIGHT)
	assert_null(_pick(3), "only a death unlocks the ability")


func test_it_raven_04_wakes_only_once() -> void:
	_imp_kills_the_ravenkeeper_tonight()
	_pick(1)
	assert_false(GameManager.can_act(_players[0]), "a dead player again after using it")
	assert_null(_pick(3), "and can't learn a second character")


func test_it_raven_05_can_pick_themselves_or_a_dead_player() -> void:
	_players[1].alive = false
	_imp_kills_the_ravenkeeper_tonight()
	var ability := _players[0].ability
	assert_true(ability.can_target(_players[0]))
	assert_true(ability.can_target(_players[1]))
	assert_eq(_learned(_pick(0)), Roles.RAVENKEEPER)


func test_it_raven_06_poisoned_ravenkeeper_still_wakes_and_can_be_lied_to() -> void:
	GameManager.add_status(_players[0], Statuses.POISONED)
	_imp_kills_the_ravenkeeper_tonight()
	GameManager.form_filler = func(form: IdentityForm) -> void:
		form.pick(_players[3], RoleReveal.new(Roles.CHEF))
	assert_true(GameManager.can_act(_players[0]), "an info ability still wakes when poisoned")
	assert_eq(_learned(_pick(3)), Roles.CHEF, "told the Storyteller's false character")


func test_it_raven_07_skipped_ravenkeeper_does_not_wake_the_next_night() -> void:
	_imp_kills_the_ravenkeeper_tonight()
	assert_true(GameManager.can_act(_players[0]))

	# The Storyteller ends the night before their turn
	GameManager.end_night()
	GameManager.start_night()
	assert_false(GameManager.can_act(_players[0]), "they didn't die tonight")
	assert_null(_pick(3))
