extends GutTest
## IT-RECLUSE: the Recluse (BotC) might register as evil, and as a Minion or Demon, even if dead.
## Seats: 0 Undertaker, 1 Recluse, 2 Poisoner, 3 Imp, 4 Slayer.

var _players: Array[PlayerState]


func before_each() -> void:
	var roles: Array[RoleDef] = [
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.UNDERTAKER, UndertakerAbility.new()),
		TestFixtures.role(Teams.Kind.OUTSIDER, Roles.RECLUSE, RecluseAbility.new()),
		TestFixtures.role(Teams.Kind.MINION, Roles.POISONER),
		TestFixtures.role(Teams.Kind.DEMON, Roles.IMP),
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.SLAYER, SlayerAbility.new()),
	]
	_players = TestFixtures.start(roles)
	watch_signals(EventBus)


func after_each() -> void:
	GameManager.reset()


## The Storyteller always makes the Recluse register as the Imp.
func _register_as_imp() -> void:
	GameManager.storyteller = func(options: Array, _reason: StringName) -> Variant:
		return options.filter(func(r: RoleDef) -> bool: return r.id == Roles.IMP).front()


func _seen_role() -> StringName:
	return Reveal.of(RevealKinds.ROLE, _players[1], _players[0]).id()


func test_it_recluse_01_offers_themselves_first_then_only_evil_roles() -> void:
	var offered: Array[StringName] = []
	GameManager.storyteller = func(options: Array, reason: StringName) -> Variant:
		assert_eq(reason, ChoiceReasons.RECLUSE_MISREGISTER)
		offered.assign(options.map(func(r: RoleDef) -> StringName: return r.id))
		return options[0]

	assert_eq(_seen_role(), Roles.RECLUSE, '"might": they can look like themselves')
	assert_eq(offered, [Roles.RECLUSE, Roles.POISONER, Roles.IMP] as Array[StringName])


func test_it_recluse_02_executed_recluse_is_learned_as_the_imp() -> void:
	_register_as_imp()
	GameManager.execute(_players[1])
	_players[0].ability.act([] as Array[PlayerState])

	var info: IdentityInfo = get_signal_parameters(EventBus, "info_told")[0]
	assert_eq(info.reveal.id(), Roles.IMP, "registers even if dead")


func test_it_recluse_03_poisoned_recluse_registers_as_themselves() -> void:
	_register_as_imp()
	GameManager.add_status(_players[1], Statuses.POISONED)
	assert_eq(_seen_role(), Roles.RECLUSE)


func test_it_recluse_04_slayer_kill_does_not_win_the_game() -> void:
	_register_as_imp()
	GameManager.set_phase(Phases.DISCUSSION)
	_players[4].ability.act([_players[1]] as Array[PlayerState])

	assert_false(_players[1].alive, "registered as the Demon")
	assert_eq(GameManager.winner, Winners.NONE, "the real Imp is still alive")


func test_it_recluse_05_registering_as_the_imp_does_not_keep_evil_alive() -> void:
	_register_as_imp()
	GameManager.execute(_players[3])
	assert_eq(GameManager.winner, Winners.GOOD, "no real Demon is left")


func test_it_recluse_06_only_changes_how_the_recluse_looks() -> void:
	_register_as_imp()
	assert_eq(Reveal.of(RevealKinds.ROLE, _players[4], _players[0]).id(), Roles.SLAYER)


func test_it_recluse_07_script_without_evil_roles_leaves_them_as_the_recluse() -> void:
	GameManager.script_roles = [_players[0].role, _players[1].role] as Array[RoleDef]
	assert_eq(_seen_role(), Roles.RECLUSE)
