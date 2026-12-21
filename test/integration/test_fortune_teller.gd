extends GutTest
## IT-FT: the Fortune Teller (BotC) picks 2 players and learns if either is a Demon. One good
## player, the red herring, registers as a Demon to them. The Fortune Teller is always seat 0.

const TEAMS := {
	Roles.CHEF: Teams.Kind.TOWNSFOLK,
	Roles.WASHERWOMAN: Teams.Kind.TOWNSFOLK,
	Roles.RECLUSE: Teams.Kind.OUTSIDER,
	Roles.POISONER: Teams.Kind.MINION,
	Roles.IMP: Teams.Kind.DEMON,
}


func before_each() -> void:
	watch_signals(EventBus)


func after_each() -> void:
	GameManager.reset()


func _role(id: StringName, ability: Ability = null) -> RoleDef:
	return TestFixtures.role(TEAMS[id], id, ability)


## Starts a game with the Fortune Teller in seat 0, then [param others] in seat order.
func _start(others: Array[RoleDef]) -> Array[PlayerState]:
	var roles: Array[RoleDef] = [
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.FORTUNE_TELLER, FortuneTellerAbility.new())
	]
	roles.append_array(others)
	return TestFixtures.start(roles)


## Seats: 1 Chef, 2 Washerwoman, 3 Poisoner, 4 Imp.
func _town() -> Array[PlayerState]:
	return _start(
		[_role(Roles.CHEF), _role(Roles.WASHERWOMAN), _role(Roles.POISONER), _role(Roles.IMP)]
	)


func _set_red_herring(players: Array[PlayerState], seat: int) -> void:
	(players[0].ability as FortuneTellerAbility).red_herring = players[seat]


## The Fortune Teller picks the players in [param seats] and returns what they were told.
func _ask(players: Array[PlayerState], seats: Array[int]) -> YesNoInfo:
	var picks: Array[PlayerState] = []
	for seat in seats:
		picks.append(players[seat])
	players[0].ability.act(picks)
	return get_signal_parameters(EventBus, "info_told")[0] as YesNoInfo


## Whether [param viewer] sees [param subject] as a Demon.
func _looks_like_demon(subject: PlayerState, viewer: PlayerState) -> bool:
	return TeamReveal.new(Teams.Kind.DEMON).matches(subject, viewer)


func test_it_ft_01_a_minion_is_not_a_demon() -> void:
	var players := _town()
	assert_false(_ask(players, [1, 3]).yes, "Chef and Poisoner: evil, but no Demon")
	assert_true(_ask(players, [1, 4]).yes, "Chef and Imp")


func test_it_ft_02_red_herring_is_a_demon_only_to_the_fortune_teller() -> void:
	var players := _town()
	_set_red_herring(players, 1)
	assert_true(_ask(players, [1, 2]).yes, "the Chef is the red herring")
	assert_false(_looks_like_demon(players[1], players[2]), "the Washerwoman sees a Townsfolk")
	assert_false(
		AlignmentReveal.new(true).matches(players[1], players[2]), "and the Chef is still good"
	)


func test_it_ft_03_fortune_teller_can_be_their_own_red_herring() -> void:
	var players := _town()
	_set_red_herring(players, 0)
	assert_true(_ask(players, [0, 1]).yes, "the Fortune Teller picked themselves")
	assert_false(_looks_like_demon(players[0], players[1]), "nobody else sees them as a Demon")


func test_it_ft_04_recluse_registering_as_the_demon_says_yes() -> void:
	# Seats: 1 Chef, 2 Recluse (registers as the Imp), 3 Imp
	var recluse := _role(Roles.RECLUSE, TestFixtures.register_as(_role(Roles.IMP)))
	var players := _start([_role(Roles.CHEF), recluse, _role(Roles.IMP)])
	assert_true(_ask(players, [1, 2]).yes)


func test_it_ft_05_dead_and_repeated_picks_still_count() -> void:
	var players := _town()
	players[4].alive = false
	assert_true(_ask(players, [4, 4]).yes, "a dead Demon picked twice is still a Demon")
	assert_false(_ask(players, [1, 1]).yes, "the Chef picked twice")


func test_it_ft_06_poisoned_fortune_teller_may_be_told_either() -> void:
	var players := _town()
	var asked := [0]
	GameManager.form_filler = func(_form: YesNoForm) -> void: asked[0] += 1
	_ask(players, [1, 2])
	assert_eq(asked[0], 0, "a healthy Fortune Teller is never asked about")

	GameManager.add_status(players[0], Statuses.POISONED)
	var allowed := []
	GameManager.form_filler = func(form: YesNoForm) -> void:
		asked[0] += 1
		for answer in [true, false]:
			form.pick(answer)
			if form.is_valid():
				allowed.append(answer)
		form.pick(true)
	assert_true(_ask(players, [1, 2]).yes, "told the Storyteller's false yes")
	assert_eq(asked[0], 1)
	assert_eq(allowed, [true, false])


func test_it_ft_07_message_names_the_picked_players() -> void:
	var info := _ask(_town(), [2, 4])
	assert_eq(TestFixtures.seats(info.among), [2, 4], "the journal needs to know who was asked")
	assert_true(info.to_view().has("yes"))
