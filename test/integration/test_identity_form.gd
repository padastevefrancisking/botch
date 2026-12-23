extends GutTest
## IT-ID: IdentityForm, "this player is the ___", as the BotC Undertaker and Ravenkeeper learn it.
## Seats: 0 Ravenkeeper (the receiver), 1 Washerwoman, 2 Butler, 3 Recluse (registers as the
## Imp), 4 Imp.

const ME := 0
const WASHERWOMAN := 1
const BUTLER := 2
const RECLUSE := 3

var _players: Array[PlayerState]


func before_each() -> void:
	var imp := TestFixtures.role(Teams.Kind.DEMON, Roles.IMP)
	var recluse_ability := TestFixtures.register_as(imp)
	var roles: Array[RoleDef] = [
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.RAVENKEEPER),
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.WASHERWOMAN),
		TestFixtures.role(Teams.Kind.OUTSIDER, Roles.BUTLER),
		TestFixtures.role(Teams.Kind.OUTSIDER, Roles.RECLUSE, recluse_ability),
		imp,
	]
	_players = TestFixtures.start(roles)


func after_each() -> void:
	GameManager.reset()


func _form(seat: int) -> IdentityForm:
	return IdentityForm.new(_players[ME], [_players[seat]] as Array[PlayerState], RevealKinds.ROLE)


func test_it_id_01_poisoned_player_may_be_told_a_role_from_any_team() -> void:
	GameManager.add_status(_players[ME], Statuses.POISONED)
	var ids := _form(BUTLER).reveals_for(_players[BUTLER]).map(
		func(r: Reveal) -> StringName: return r.id()
	)
	assert_eq(ids[0], Roles.BUTLER, "the truth comes first")
	assert_eq(ids.count(Roles.BUTLER), 1)
	assert_has(ids, Roles.IMP)
	assert_has(ids, Roles.WASHERWOMAN)


func test_it_id_02_the_registered_role_is_the_truth() -> void:
	var form := _form(RECLUSE)
	assert_eq(form.picked.id(), Roles.IMP)
	assert_false(form.needs_storyteller(), "one subject and healthy: nothing to decide")
	form.pick(_players[RECLUSE], RoleReveal.new(Roles.RECLUSE))
	assert_false(form.is_valid(), "the real role is a lie while they register as the Imp")


func test_it_id_03_only_a_subject_can_be_named() -> void:
	var form := _form(BUTLER)
	form.pick(_players[WASHERWOMAN], RoleReveal.new(Roles.WASHERWOMAN))
	assert_false(form.is_valid(), "true, but not about the player asked about")


func test_it_id_04_poisoned_player_is_never_told_their_own_role() -> void:
	# Only one player has each role, so being told their own would give the poison away.
	GameManager.add_status(_players[ME], Statuses.POISONED)
	var form := _form(BUTLER)
	form.pick(_players[BUTLER], RoleReveal.new(Roles.RAVENKEEPER))
	assert_false(form.is_valid())

	# The role they believe they have counts, as for a Drunk
	_players[ME].shown_role = _players[WASHERWOMAN].role
	var ids := _form(BUTLER).reveals_for(_players[BUTLER]).map(
		func(r: Reveal) -> StringName: return r.id()
	)
	assert_does_not_have(ids, Roles.WASHERWOMAN)
	assert_has(ids, Roles.RAVENKEEPER)
