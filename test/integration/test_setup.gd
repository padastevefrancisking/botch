extends GutTest
## IT-SETUP: the bag, and the Storyteller's choices before the first night (BotC).


func after_each() -> void:
	GameManager.answers = null
	GameManager.reset()


func _roles(ids: Array[StringName]) -> Array[RoleDef]:
	var script := TroubleBrewing.script_roles()
	var out: Array[RoleDef] = []
	for id in ids:
		out.append(script[Roles.ALL.find(id)])
	return out


func test_it_setup_01_rule_07_baron_swaps_two_townsfolk_for_outsiders() -> void:
	var with_baron: Array[StringName] = [
		Roles.CHEF, Roles.EMPATH, Roles.MONK, Roles.DRUNK, Roles.SAINT, Roles.BARON, Roles.IMP
	]
	var expected: Dictionary[Teams.Kind, int] = {
		Teams.Kind.TOWNSFOLK: 3, Teams.Kind.OUTSIDER: 2, Teams.Kind.MINION: 1, Teams.Kind.DEMON: 1
	}
	assert_eq_deep(Bag.counts_for(7, _roles(with_baron)), expected)
	assert_true(Bag.is_valid(_roles(with_baron)))

	with_baron[5] = Roles.SPY
	assert_false(Bag.is_valid(_roles(with_baron)), "too many Outsiders without the Baron")


func test_it_setup_02_drunk_is_shown_a_townsfolk_not_in_play() -> void:
	var offered: Array = []
	var players := TroubleBrewing.start([Roles.DRUNK, Roles.CHEF, Roles.SPY, Roles.IMP])
	GameManager.storyteller = func(options: Array, reason: StringName) -> Variant:
		assert_eq(reason, ChoiceReasons.DRUNK_FAKE_ROLE)
		offered.assign(options.map(func(r: RoleDef) -> StringName: return r.id))
		return options.back()
	GameManager.prepare()

	assert_eq(offered.size(), 12, "every Townsfolk but the Chef")
	assert_does_not_have(offered, Roles.CHEF)
	assert_eq(players[0].shown_role.id, Roles.MAYOR)
	assert_eq(players[0].role.id, Roles.DRUNK, "abilities still see the Drunk")


func test_it_setup_03_red_herring_is_always_good() -> void:
	var offered: Array = []
	var players := TroubleBrewing.start(
		[Roles.FORTUNE_TELLER, Roles.RECLUSE, Roles.SPY, Roles.CHEF, Roles.IMP]
	)
	GameManager.storyteller = func(options: Array, _reason: StringName) -> Variant:
		offered.assign(options)
		return options[0]
	GameManager.prepare()

	assert_eq(TestFixtures.seats(offered), [0, 1, 3], "not the Spy, who only registers as good")
	assert_true(players[0].has_status(Statuses.RED_HERRING), "it may be the Fortune Teller")


func test_it_setup_04_rule_04_no_role_is_dealt_twice() -> void:
	assert_true(Bag.is_valid(_roles([Roles.CHEF, Roles.EMPATH, Roles.MONK, Roles.SPY, Roles.IMP])))
	assert_false(Bag.is_valid(_roles([Roles.CHEF, Roles.CHEF, Roles.MONK, Roles.SPY, Roles.IMP])))


func test_it_setup_05_rule_01_too_few_or_too_many_players() -> void:
	assert_false(Bag.is_valid(_roles([Roles.CHEF, Roles.EMPATH, Roles.SPY, Roles.IMP])))
	assert_false(Bag.is_valid(_roles(Roles.ALL.slice(0, 16))))


func test_it_setup_06_drunk_who_thinks_they_are_the_fortune_teller() -> void:
	var players := TroubleBrewing.start([Roles.DRUNK, Roles.CHEF, Roles.SPY, Roles.IMP])
	TroubleBrewing.answer({ChoiceReasons.DRUNK_FAKE_ROLE: [Roles.FORTUNE_TELLER]})
	GameManager.prepare()
	assert_eq(players[0].shown_role.id, Roles.FORTUNE_TELLER)
	for p in players:
		assert_false(p.has_status(Statuses.RED_HERRING), "only a real Fortune Teller has one")


func test_it_setup_08_rule_40_a_departed_player_is_no_red_herring() -> void:
	var players := TroubleBrewing.start(
		[Roles.FORTUNE_TELLER, Roles.RECLUSE, Roles.SPY, Roles.CHEF, Roles.IMP]
	)
	GameManager.depart(players[3])

	# Nothing answered yet, so the question stays open
	GameManager.answers = Answers.new([])
	GameManager.prepare()
	assert_eq(GameManager.answers.open["options"], [players[0].id, players[1].id])

	# A changed game could still send their id
	GameManager.answers = Answers.new([players[3].id])
	GameManager.prepare()
	assert_true(GameManager.answers.has_bad_answer)
	assert_false(players[3].has_status(Statuses.RED_HERRING))
