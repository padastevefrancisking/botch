extends GutTest
## IT-UND: the Undertaker (BotC) learns which character died by execution today. An execution
## that kills nobody teaches nothing. The Undertaker is always seat 0.
## Seats: 1 Chef, 2 Drunk (believes they're the Washerwoman), 3 Recluse (registers as the Imp),
## 4 Poisoner, 5 Imp.

const TEAMS := {
	Roles.CHEF: Teams.Kind.TOWNSFOLK,
	Roles.WASHERWOMAN: Teams.Kind.TOWNSFOLK,
	Roles.DRUNK: Teams.Kind.OUTSIDER,
	Roles.RECLUSE: Teams.Kind.OUTSIDER,
	Roles.POISONER: Teams.Kind.MINION,
	Roles.IMP: Teams.Kind.DEMON,
}

var _players: Array[PlayerState]


func before_each() -> void:
	watch_signals(EventBus)
	var roles: Array[RoleDef] = [
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.UNDERTAKER, UndertakerAbility.new()),
		_role(Roles.CHEF),
		_role(Roles.DRUNK),
		_role(Roles.RECLUSE, TestFixtures.register_as(_role(Roles.IMP))),
		_role(Roles.POISONER),
		_role(Roles.IMP),
	]
	_players = TestFixtures.start(roles)
	_players[2].shown_role = _role(Roles.WASHERWOMAN)


func after_each() -> void:
	GameManager.reset()


func _role(id: StringName, ability: Ability = null) -> RoleDef:
	return TestFixtures.role(TEAMS[id], id, ability)


## The Undertaker wakes. Returns what they were told, or null if nothing.
func _night() -> IdentityInfo:
	var before: int = get_signal_emit_count(EventBus, "info_told")
	_players[0].ability.act([] as Array[PlayerState])
	if get_signal_emit_count(EventBus, "info_told") == before:
		return null
	return get_signal_parameters(EventBus, "info_told")[0] as IdentityInfo


func _learned(info: IdentityInfo) -> StringName:
	return info.reveal.id() if info != null else &""


func test_it_und_01_executed_drunk_is_learned_as_the_drunk() -> void:
	GameManager.execute(_players[2])
	var info := _night()
	assert_eq(_learned(info), Roles.DRUNK, "the real role, not the Washerwoman they believed")
	assert_eq(info.subject, _players[2])


func test_it_und_02_executing_a_dead_player_teaches_nothing() -> void:
	_players[1].alive = false
	GameManager.execute(_players[1])
	assert_null(_night(), "nobody died by execution")


func test_it_und_03_only_a_death_by_execution_counts() -> void:
	GameManager.kill(_players[1], _players[5], DeathCauses.DEMON)
	assert_null(_night(), "a Demon kill isn't an execution")

	# Executed by day, then someone else dies that night before the Undertaker wakes
	GameManager.execute(_players[4])
	GameManager.kill(_players[1], _players[5], DeathCauses.DEMON)
	assert_eq(_learned(_night()), Roles.POISONER)


func test_it_und_04_executed_recluse_can_be_learned_as_the_imp() -> void:
	GameManager.execute(_players[3])
	assert_eq(_learned(_night()), Roles.IMP, "the Recluse registers as the Imp")


func test_it_und_05_a_day_without_an_execution_teaches_nothing() -> void:
	GameManager.execute(_players[1])
	assert_eq(_learned(_night()), Roles.CHEF)
	assert_null(_night(), "the next night, after a day with no execution")


func test_it_und_06_poisoned_undertaker_is_asked_once_about_the_executed_only() -> void:
	GameManager.add_status(_players[0], Statuses.POISONED)
	GameManager.execute(_players[1])
	var subjects := []
	GameManager.form_filler = func(form: IdentityForm) -> void:
		subjects.append_array(form.truths.keys())
		form.pick(_players[1], RoleReveal.new(Roles.IMP))
	var info := _night()
	assert_eq(subjects, [_players[1]], "only the executed player can be named")
	assert_eq(_learned(info), Roles.IMP, "told the Storyteller's false role")


func test_it_und_07_skipped_undertaker_does_not_learn_it_the_next_night() -> void:
	GameManager.start_night()
	GameManager.end_night()
	GameManager.execute(_players[1])
	GameManager.start_night()
	assert_true(GameManager.can_act(_players[0]))

	# The Storyteller ends the night before their turn. Nobody is executed the next day
	GameManager.end_night()
	GameManager.start_night()
	assert_false(GameManager.can_act(_players[0]), "nobody was executed today")
	assert_null(_night())
