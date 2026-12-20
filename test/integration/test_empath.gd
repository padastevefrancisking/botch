extends GutTest
## IT-EMP: the Empath (BotC) learns how many of their two living neighbours are evil.
## The Empath is always seat 0.

const TEAMS := {
	Roles.CHEF: Teams.Kind.TOWNSFOLK,
	Roles.WASHERWOMAN: Teams.Kind.TOWNSFOLK,
	Roles.BUTLER: Teams.Kind.OUTSIDER,
	Roles.RECLUSE: Teams.Kind.OUTSIDER,
	Roles.POISONER: Teams.Kind.MINION,
	Roles.SPY: Teams.Kind.MINION,
	Roles.IMP: Teams.Kind.DEMON,
}


func before_each() -> void:
	watch_signals(EventBus)


func after_each() -> void:
	GameManager.reset()


func _role(id: StringName, ability: Ability = null) -> RoleDef:
	return TestFixtures.role(TEAMS[id], id, ability)


## Starts a game with the Empath in seat 0, then [param others] in seat order.
func _start(others: Array[RoleDef]) -> Array[PlayerState]:
	var roles: Array[RoleDef] = [
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.EMPATH, EmpathAbility.new())
	]
	roles.append_array(others)
	return TestFixtures.start(roles)


func _act(players: Array[PlayerState]) -> CountInfo:
	players[0].ability.act([] as Array[PlayerState])
	return get_signal_parameters(EventBus, "info_told")[0] as CountInfo


## Seats: 1 Imp, 2 Chef, 3 Washerwoman, 4 Poisoner.
func _evil_on_both_sides() -> Array[PlayerState]:
	return _start(
		[_role(Roles.IMP), _role(Roles.CHEF), _role(Roles.WASHERWOMAN), _role(Roles.POISONER)]
	)


func test_it_emp_01_neighbours_wrap_around_the_circle() -> void:
	var info := _act(_evil_on_both_sides())
	assert_eq(TestFixtures.seats(info.among), [1, 4], "the last seat sits next to seat 0")
	assert_eq(info.count, 2)


func test_it_emp_02_skips_dead_and_departed_players() -> void:
	# Seats: 1 Poisoner (dead), 2 Chef, 3 Washerwoman, 4 Imp, 5 Butler (departed)
	var players := _start(
		[
			_role(Roles.POISONER),
			_role(Roles.CHEF),
			_role(Roles.WASHERWOMAN),
			_role(Roles.IMP),
			_role(Roles.BUTLER),
		]
	)
	players[1].alive = false
	players[5].departed = true
	var info := _act(players)
	assert_eq(TestFixtures.seats(info.among), [2, 4])
	assert_eq(info.count, 1, "the dead Poisoner isn't counted, the Imp past the Butler is")


func test_it_emp_03_counts_what_neighbours_register_as() -> void:
	# Seats: 1 Spy (registers as the Butler), 2 Chef, 3 Imp, 4 Recluse (registers as the Imp)
	var spy := _role(Roles.SPY, TestFixtures.register_as(_role(Roles.BUTLER)))
	var recluse := _role(Roles.RECLUSE, TestFixtures.register_as(_role(Roles.IMP)))
	var info := _act(_start([spy, _role(Roles.CHEF), _role(Roles.IMP), recluse]))
	assert_eq(info.count, 1, "the Recluse looks evil, the Spy doesn't")


func test_it_emp_04_poisoned_empath_is_told_at_most_two() -> void:
	var players := _evil_on_both_sides()
	GameManager.add_status(players[0], Statuses.POISONED)
	var allowed := []
	GameManager.form_filler = func(form: CountForm) -> void:
		for n in range(-1, 6):
			form.pick(n)
			if form.is_valid():
				allowed.append(n)
		form.pick(0)
	assert_eq(_act(players).count, 0, "told the Storyteller's pick")
	assert_eq(allowed, [0, 1, 2], "never more than the two neighbours")
