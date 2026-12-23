extends GutTest
## IT-SPY: the Spy (BotC) sees the Grimoire each night, and might register as good, and as a
## Townsfolk or Outsider, even if dead.
## Seats: 0 Spy, 1 Chef, 2 Drunk (believes they're the Empath), 3 Recluse (registers as the Imp
## when the Storyteller can choose), 4 Imp, 5 Undertaker, 6 Butler.

var _players: Array[PlayerState]


func before_each() -> void:
	watch_signals(EventBus)
	var roles: Array[RoleDef] = [
		TestFixtures.role(Teams.Kind.MINION, Roles.SPY, SpyAbility.new()),
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.CHEF),
		TestFixtures.role(Teams.Kind.OUTSIDER, Roles.DRUNK, DrunkAbility.new()),
		TestFixtures.role(Teams.Kind.OUTSIDER, Roles.RECLUSE, RecluseAbility.new()),
		TestFixtures.role(Teams.Kind.DEMON, Roles.IMP),
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.UNDERTAKER, UndertakerAbility.new()),
		TestFixtures.role(Teams.Kind.OUTSIDER, Roles.BUTLER, ButlerAbility.new()),
	]
	_players = TestFixtures.start(roles)
	var drunk := _players[2].ability as DrunkAbility
	drunk.believe(TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.EMPATH))


func after_each() -> void:
	GameManager.reset()


func _act(seat: int, targets: Array[PlayerState] = []) -> void:
	_players[seat].ability.act(targets)


func _grimoire() -> Array[GrimoireEntry]:
	var info: GrimoireInfo = get_signal_parameters(EventBus, "info_told")[0]
	return info.entries


## The Storyteller picks [param spy_as] for the Spy, and the Imp for the Recluse.
func _register_spy_as(spy_as: StringName) -> void:
	GameManager.storyteller = func(options: Array, reason: StringName) -> Variant:
		var wanted := spy_as if reason == ChoiceReasons.SPY_MISREGISTER else Roles.IMP
		return options.filter(func(r: RoleDef) -> bool: return r.id == wanted).front()


func _seen_role() -> StringName:
	return Reveal.of(RevealKinds.ROLE, _players[0], _players[5]).id()


func test_it_spy_01_sees_real_roles_not_what_players_register_as() -> void:
	_register_spy_as(Roles.CHEF)
	_act(0)
	var pages := _grimoire()
	assert_eq(pages.size(), 7)
	assert_eq(pages[0].role_id, Roles.SPY)
	assert_eq(pages[2].role_id, Roles.DRUNK)
	assert_eq(pages[2].believed_id, Roles.EMPATH)
	assert_eq(pages[3].role_id, Roles.RECLUSE, "not the Imp they register as")


func test_it_spy_02_sees_statuses_and_reminders_as_they_are_now() -> void:
	GameManager.add_status(_players[1], Statuses.POISONED)
	GameManager.start_night()
	GameManager.add_status(_players[1], Statuses.RED_HERRING)
	_act(6, [_players[1]] as Array[PlayerState])
	_players[4].alive = false
	_act(0)

	var expected: Array[StringName] = [Statuses.RED_HERRING, Statuses.MASTER]
	assert_eq(_grimoire()[1].statuses, expected, "last night's poison is gone")
	assert_false(_grimoire()[4].alive)


func test_it_spy_03_the_grimoire_is_a_snapshot() -> void:
	_act(0)
	_players[1].alive = false
	GameManager.add_status(_players[1], Statuses.POISONED)
	assert_true(_grimoire()[1].alive)
	assert_eq(_grimoire()[1].statuses.size(), 0)


func test_it_spy_04_healthy_spy_cannot_be_lied_to() -> void:
	var form := GrimoireForm.new(_players[0])
	assert_false(form.needs_storyteller())
	form.pick(_players[4], Roles.CHEF)
	assert_false(form.is_valid())


func test_it_spy_05_poisoned_spy_can_be_lied_to_without_finding_out() -> void:
	GameManager.add_status(_players[0], Statuses.POISONED)
	assert_true(GameManager.can_act(_players[0]), "not waking would give it away")

	GameManager.form_filler = func(form: InfoForm) -> void:
		(form as GrimoireForm).pick(_players[4], Roles.CHEF)
	_act(0)
	assert_eq(_grimoire()[4].role_id, Roles.CHEF)
	assert_false(_grimoire()[0].statuses.has(Statuses.POISONED), "their own page hides it")


func test_it_spy_06_a_lie_must_be_believable() -> void:
	GameManager.add_status(_players[0], Statuses.POISONED)
	var form := GrimoireForm.new(_players[0])
	form.pick(_players[0], Roles.CHEF)
	assert_false(form.is_valid(), "they know their own role")

	form.pick_default()
	form.pick(_players[4], Roles.SLAYER)
	assert_false(form.is_valid(), "the Slayer isn't on this script")


func test_it_spy_07_registering_offers_themselves_first_then_only_good_roles() -> void:
	var offered: Array[StringName] = []
	GameManager.storyteller = func(options: Array, _reason: StringName) -> Variant:
		offered.assign(options.map(func(r: RoleDef) -> StringName: return r.id))
		return options[0]

	assert_eq(_seen_role(), Roles.SPY)
	assert_eq(offered[0], Roles.SPY)
	assert_eq(offered.size(), 6, "the Spy and the 5 good roles")
	assert_false(offered.has(Roles.IMP))


func test_it_spy_08_dead_spy_still_registers_but_sees_nothing() -> void:
	_register_spy_as(Roles.CHEF)
	GameManager.execute(_players[0])
	_act(0)
	assert_signal_not_emitted(EventBus, "info_told")

	_act(5)
	var learned: IdentityInfo = get_signal_parameters(EventBus, "info_told")[0]
	assert_eq(learned.reveal.id(), Roles.CHEF, "the Undertaker is fooled")


func test_it_spy_09_poisoned_spy_registers_as_the_spy() -> void:
	_register_spy_as(Roles.CHEF)
	GameManager.add_status(_players[0], Statuses.POISONED)
	assert_eq(_seen_role(), Roles.SPY)


func test_it_spy_10_view_holds_only_ids_and_values() -> void:
	GameManager.add_status(_players[1], Statuses.RED_HERRING)
	_act(0)
	var info: GrimoireInfo = get_signal_parameters(EventBus, "info_told")[0]
	var statuses: Array[StringName] = [Statuses.RED_HERRING]
	var chef := {
		"player": &"p1",
		"role_id": Roles.CHEF,
		"believed_id": Roles.CHEF,
		"alive": true,
		"statuses": statuses,
	}
	assert_eq(info.to_view()["entries"][1], chef)
