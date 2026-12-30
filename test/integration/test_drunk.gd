extends GutTest
## IT-DRUNK: the Drunk (BotC) believes they are a Townsfolk. They wake and pick like that role, but
## nothing they do has an effect, and what they learn may be false.
## Seats: 0 Drunk, 1 Chef, 2 Imp, 3 Librarian.

var _players: Array[PlayerState]


func before_each() -> void:
	var roles: Array[RoleDef] = [
		TestFixtures.role(Teams.Kind.OUTSIDER, Roles.DRUNK, DrunkAbility.new()),
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.CHEF),
		TestFixtures.role(Teams.Kind.DEMON, Roles.IMP),
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.LIBRARIAN),
	]
	_players = TestFixtures.start(roles)
	watch_signals(EventBus)


func after_each() -> void:
	GameManager.reset()


func _believe(role_id: StringName, ability: Ability) -> void:
	var drunk := _players[0].ability as DrunkAbility
	drunk.believe(TestFixtures.role(Teams.Kind.TOWNSFOLK, role_id, ability))


func _act(seats: Array[int]) -> void:
	var targets: Array[PlayerState] = []
	for seat in seats:
		targets.append(_players[seat])
	_players[0].ability.act(targets)


func test_it_drunk_01_picks_by_the_believed_roles_rules() -> void:
	_believe(Roles.MONK, MonkAbility.new())
	assert_eq(_players[0].ability.target_count(), 1)
	assert_false(_players[0].ability.can_target(_players[0]), "a Monk can't pick themselves")


func test_it_drunk_02_monk_wakes_but_protects_nobody() -> void:
	_believe(Roles.MONK, MonkAbility.new())
	assert_true(GameManager.can_act(_players[0]), "not waking would give it away")

	_act([1])
	GameManager.kill(_players[1], _players[2], DeathCauses.DEMON)
	assert_false(_players[1].alive)


func test_it_drunk_03_empath_learns_about_their_own_neighbours() -> void:
	_believe(Roles.EMPATH, EmpathAbility.new())
	_act([])
	assert_signal_emit_count(EventBus, "info_told", 1)

	var info: CountInfo = get_signal_parameters(EventBus, "info_told")[0]
	assert_eq(TestFixtures.seats(info.among), [1, 3])


func test_it_drunk_04_fortune_teller_can_be_lied_to_while_healthy() -> void:
	_believe(Roles.FORTUNE_TELLER, FortuneTellerAbility.new())
	GameManager.form_filler = func(form: InfoForm) -> void: (form as YesNoForm).pick(false)
	_act([1, 2])

	var info: YesNoInfo = get_signal_parameters(EventBus, "info_told")[0]
	assert_false(info.yes, "told no, although they picked the Imp")


func test_it_drunk_05_undertaker_still_learns_a_role() -> void:
	_believe(Roles.UNDERTAKER, UndertakerAbility.new())
	GameManager.execute(_players[1])
	_act([])
	assert_signal_emit_count(EventBus, "info_told", 1)


func test_it_drunk_06_ravenkeeper_wakes_when_killed_at_night() -> void:
	_believe(Roles.RAVENKEEPER, RavenkeeperAbility.new())
	GameManager.set_phase(Phases.NIGHT)
	GameManager.kill(_players[0], _players[2], DeathCauses.DEMON)
	assert_true(GameManager.can_act(_players[0]))

	_act([1])
	assert_signal_emit_count(EventBus, "info_told", 1)


func test_it_drunk_07_slayer_cannot_kill_the_demon() -> void:
	_believe(Roles.SLAYER, SlayerAbility.new())
	GameManager.set_phase(Phases.DISCUSSION)
	_act([2])
	assert_true(_players[2].alive)


func test_it_drunk_08_soldier_dies_to_the_demon() -> void:
	_believe(Roles.SOLDIER, SoldierAbility.new())
	GameManager.kill(_players[0], _players[2], DeathCauses.DEMON)
	assert_false(_players[0].alive)


func test_it_drunk_09_virgin_does_not_execute_the_nominator() -> void:
	_believe(Roles.VIRGIN, VirginAbility.new())
	EventBus.player_nominated.emit(_players[0].id, _players[1].id)
	assert_true(_players[1].alive)


func test_it_drunk_10_believed_ability_stops_listening_when_the_game_ends() -> void:
	var before := EventBus.player_died.get_connections().size()
	_believe(Roles.UNDERTAKER, UndertakerAbility.new())
	GameManager.reset()
	assert_eq(EventBus.player_died.get_connections().size(), before)


func test_it_drunk_11_rule_08_ravenkeeper_who_picks_themself() -> void:
	_believe(Roles.RAVENKEEPER, RavenkeeperAbility.new())
	for is_poisoned: bool in [false, true]:
		if is_poisoned:
			GameManager.add_status(_players[0], Statuses.POISONED)
		var myself: Array[PlayerState] = [_players[0]]
		var form := IdentityForm.new(_players[0], myself, RevealKinds.ROLE)
		var asked := InfoQuestion.new(form).to_view()
		assert_eq(asked["info"]["reveal_id"], Roles.RAVENKEEPER)
		assert_eq(asked["options"]["reveals"], {_players[0].id: [Roles.RAVENKEEPER]})
		assert_false(asked["may_be_false"], "there is nothing to choose")
		for role_id: StringName in [Roles.DRUNK, Roles.CHEF]:
			var answer := {"player": _players[0].id, "reveal": role_id}
			assert_false(InfoQuestion.new(form).take(answer), role_id)

	# Somebody else can still be anything
	var other: Array[PlayerState] = [_players[1]]
	var about_other := IdentityForm.new(_players[0], other, RevealKinds.ROLE)
	assert_true(about_other.may_be_false())
	assert_gt(about_other.reveals_for(_players[1]).size(), 1)
