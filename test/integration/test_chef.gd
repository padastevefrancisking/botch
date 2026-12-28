extends GutTest
## IT-CHEF: the Chef (BotC) learns how many pairs of evil players sit next to each other.
## The Chef is always seat 0. Counting the pairs is covered by UT-SEAT-07 to UT-SEAT-09.

const TEAMS := {
	Roles.WASHERWOMAN: Teams.Kind.TOWNSFOLK,
	Roles.EMPATH: Teams.Kind.TOWNSFOLK,
	Roles.SAINT: Teams.Kind.OUTSIDER,
	Roles.RECLUSE: Teams.Kind.OUTSIDER,
	Roles.BUTLER: Teams.Kind.OUTSIDER,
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


## Starts a game with the Chef in seat 0 and [param others] after, and returns what they learn.
## [param filler] answers for the Storyteller. It's set after the start, which resets it.
func _act(others: Array[RoleDef], poisoned := false, filler := Callable()) -> PairInfo:
	var roles: Array[RoleDef] = [
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.CHEF, ChefAbility.new())
	]
	roles.append_array(others)
	var chef := TestFixtures.start(roles)[0]
	if poisoned:
		GameManager.add_status(chef, Statuses.POISONED)
	if filler.is_valid():
		GameManager.form_filler = filler
	chef.ability.act([] as Array[PlayerState])
	return get_signal_parameters(EventBus, "info_told")[0] as PairInfo


func test_it_chef_01_counts_what_players_register_as() -> void:
	# Seats: 1 Imp, 2 Spy (registers as the Butler), 3 Washerwoman, 4 Saint
	var spy := _role(Roles.SPY, TestFixtures.register_as(_role(Roles.BUTLER)))
	var others: Array[RoleDef] = [
		_role(Roles.IMP), spy, _role(Roles.WASHERWOMAN), _role(Roles.SAINT)
	]
	assert_eq(_act(others).count, 0, "the Spy next to the Imp looks good")

	# Seats: 1 Imp, 2 Recluse (registers as the Imp), 3 Washerwoman, 4 Poisoner
	GameManager.reset()
	var recluse := _role(Roles.RECLUSE, TestFixtures.register_as(_role(Roles.IMP)))
	others = [_role(Roles.IMP), recluse, _role(Roles.WASHERWOMAN), _role(Roles.POISONER)]
	assert_eq(_act(others).count, 1, "the Recluse next to the Imp looks evil")


func test_it_chef_02_healthy_chef_is_not_asked_and_learns_no_names() -> void:
	var asked := [0]
	var filler := func(_form: PairForm) -> void: asked[0] += 1
	var others: Array[RoleDef] = [
		_role(Roles.IMP), _role(Roles.POISONER), _role(Roles.WASHERWOMAN), _role(Roles.EMPATH)
	]
	var info := _act(others, false, filler)
	assert_eq(asked[0], 0)
	assert_eq(info.count, 1)
	assert_does_not_have(info.to_view().keys(), "among", "the view can't point at the evil pair")


func test_it_chef_03_poisoned_chef_gets_the_storytellers_pick() -> void:
	var allowed := []
	var filler := func(form: PairForm) -> void:
		for n in range(-1, 7):
			form.pick(n)
			if form.is_valid():
				allowed.append(n)
		form.pick(3)
	var others: Array[RoleDef] = [
		_role(Roles.IMP), _role(Roles.POISONER), _role(Roles.WASHERWOMAN), _role(Roles.EMPATH)
	]
	assert_eq(_act(others, true, filler).count, 3, "told the Storyteller's pick, not the true 1")
	assert_eq(allowed, [0, 1, 2, 3, 4, 5], "from 0 up to the number of players in play")
