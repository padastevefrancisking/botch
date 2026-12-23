extends GutTest
## IT-REVEAL: what information abilities "see" (rules.md glossary "Register as", RULE-08, RULE-63).
## Seat 0 looks at seat 1.

var _players: Array[PlayerState]


func after_each() -> void:
	GameManager.reset()


func _viewer() -> PlayerState:
	return _players[0]


func _subject() -> PlayerState:
	return _players[1]


func test_it_reveal_01_rule_08_information_sees_the_real_role() -> void:
	var roles := TestFixtures.roles(
		[Teams.Kind.TOWNSFOLK, Teams.Kind.OUTSIDER, Teams.Kind.TOWNSFOLK]
	)
	_players = TestFixtures.start(roles)
	_subject().shown_role = roles[2]

	assert_true(RoleReveal.new(roles[1].id).matches(_subject(), _viewer()))
	assert_false(RoleReveal.new(roles[2].id).matches(_subject(), _viewer()))
	assert_true(TeamReveal.new(Teams.Kind.OUTSIDER).matches(_subject(), _viewer()))
	assert_eq(Reveal.of(RevealKinds.ROLE, _subject(), _viewer()).id(), roles[1].id)


func test_it_reveal_02_rule_50_registers_as_another_role() -> void:
	var townsfolk := TestFixtures.role(Teams.Kind.TOWNSFOLK, &"ROLE_TEST_TOWNSFOLK")
	var roles := TestFixtures.roles([Teams.Kind.TOWNSFOLK, Teams.Kind.MINION])
	roles[1].ability = TestFixtures.register_as(townsfolk)
	_players = TestFixtures.start(roles)

	assert_true(RoleReveal.new(townsfolk.id).matches(_subject(), _viewer()))
	assert_false(RoleReveal.new(roles[1].id).matches(_subject(), _viewer()))
	assert_true(TeamReveal.new(Teams.Kind.TOWNSFOLK).matches(_subject(), _viewer()))
	assert_true(AlignmentReveal.new(false).matches(_subject(), _viewer()), "registers as good")
	assert_eq(Reveal.of(RevealKinds.ROLE, _subject(), _viewer()).id(), townsfolk.id)


func test_it_reveal_03_poisoned_player_registers_as_their_real_role() -> void:
	var townsfolk := TestFixtures.role(Teams.Kind.TOWNSFOLK, &"ROLE_TEST_TOWNSFOLK")
	var roles := TestFixtures.roles([Teams.Kind.TOWNSFOLK, Teams.Kind.MINION])
	roles[1].ability = TestFixtures.register_as(townsfolk)
	_players = TestFixtures.start(roles)
	GameManager.add_status(_subject(), Statuses.POISONED)

	assert_true(RoleReveal.new(roles[1].id).matches(_subject(), _viewer()))
	assert_true(AlignmentReveal.new(true).matches(_subject(), _viewer()), "registers as evil")
