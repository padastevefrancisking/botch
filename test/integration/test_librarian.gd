extends GutTest
## IT-LIB: the Librarian (BotC): "one of these two players is a particular Outsider, or none
## are in play". It's the "pinpoint info" kind of play (roster-draft §2), built with OneOfInfo.

var _roles: Dictionary[StringName, RoleDef] = {}


func before_each() -> void:
	_roles.clear()
	_add(Roles.LIBRARIAN, Teams.Kind.TOWNSFOLK, LibrarianAbility.new())
	_add(Roles.WASHERWOMAN, Teams.Kind.TOWNSFOLK)
	_add(Roles.CHEF, Teams.Kind.TOWNSFOLK)
	_add(Roles.BUTLER, Teams.Kind.OUTSIDER)
	_add(Roles.SAINT, Teams.Kind.OUTSIDER)
	_add(Roles.DRUNK, Teams.Kind.OUTSIDER)
	_add(Roles.SPY, Teams.Kind.MINION)
	_add(Roles.IMP, Teams.Kind.DEMON)
	watch_signals(EventBus)


func after_each() -> void:
	GameManager.reset()


func _add(id: StringName, team: Teams.Kind, ability: Ability = null) -> void:
	_roles[id] = TestFixtures.role(team, id, ability)


## Seats players with [param ids] in order. The script is every role in [member _roles].
func _start(ids: Array[StringName]) -> Array[PlayerState]:
	var in_play: Array[RoleDef] = []
	for id in ids:
		in_play.append(_roles[id])
	var script: Array[RoleDef] = []
	script.assign(_roles.values())
	GameManager.setup(in_play, script)
	return GameManager.players


func _act(librarian: PlayerState) -> void:
	var no_targets: Array[PlayerState] = []
	librarian.ability.act(no_targets)


func _told() -> Info:
	return get_signal_parameters(EventBus, "info_told")[0]


func _reveal_ids(infos: Array[Info]) -> Array:
	return infos.map(func(i: Info) -> StringName: return i.reveal.id())


## p0 Librarian, p1 Washerwoman, p2 Butler, p3 Imp.
func _with_butler() -> Array[PlayerState]:
	return _start([Roles.LIBRARIAN, Roles.WASHERWOMAN, Roles.BUTLER, Roles.IMP])


func test_it_lib_01_shows_the_outsider_and_one_decoy() -> void:
	var p := _with_butler()
	_act(p[0])
	var info := _told() as OneOfInfo
	assert_not_null(info, "told a OneOfInfo")
	assert_eq(info.subject, p[2])
	assert_eq(info.reveal.id(), Roles.BUTLER)
	assert_eq(info.among.size(), 2)
	assert_has(info.among, p[2])
	assert_does_not_have(info.among, p[0], "never shown themselves")


func test_it_lib_02_net_07_view_does_not_say_which_one() -> void:
	_act(_with_butler()[0])
	var view := _told().to_view()
	assert_false(view.has("subject"))
	# The default Storyteller picks the first decoy option (p1); seat order hides the answer.
	assert_eq(view["among"], [&"p1", &"p2"])


func test_it_lib_03_no_outsiders_means_a_count_of_zero() -> void:
	var p := _start([Roles.LIBRARIAN, Roles.WASHERWOMAN, Roles.IMP])
	_act(p[0])
	var info := _told() as CountInfo
	assert_not_null(info, "told a CountInfo")
	assert_eq(info.count, 0)
	assert_eq(info.reveal.id(), Teams.get_id(Teams.Kind.OUTSIDER))


func test_it_lib_04_rule_08_sees_the_real_role_not_the_shown_one() -> void:
	var p := _start([Roles.LIBRARIAN, Roles.WASHERWOMAN, Roles.DRUNK, Roles.IMP])
	p[2].shown_role = _roles[Roles.CHEF]
	_act(p[0])
	var info := _told() as OneOfInfo
	assert_eq(info.subject, p[2])
	assert_eq(info.reveal.id(), Roles.DRUNK)


func test_it_lib_05_player_registering_as_an_outsider_can_be_shown() -> void:
	_roles[Roles.SPY].ability = TestFixtures.register_as(_roles[Roles.BUTLER])
	var p := _start([Roles.LIBRARIAN, Roles.WASHERWOMAN, Roles.SPY, Roles.IMP])
	_act(p[0])
	var info := _told() as OneOfInfo
	assert_not_null(info, "the Spy counts as an Outsider, so it's not a zero count")
	assert_eq(info.subject, p[2])
	assert_eq(info.reveal.id(), Roles.BUTLER, "shown as the role they register as")


func test_it_lib_06_rule_50_hexed_librarian_is_told_another_outsider() -> void:
	var p := _with_butler()
	GameManager.add_status(p[0], Statuses.POISONED)
	GameManager.storyteller = func(options: Array, _reason: StringName) -> Variant:
		return options[-1]
	_act(p[0])
	var told := _told()
	assert_ne(told.reveal.id(), Roles.BUTLER, "the false version was picked")
	assert_true(
		GameManager.script_role(told.reveal.id()).team == Teams.Kind.OUTSIDER,
		"still an Outsider, so it doesn't give the hex away"
	)


func test_it_lib_07_one_of_false_versions_stay_on_team_and_scale() -> void:
	var p := _with_butler()
	var one: Array[PlayerState] = [p[1]]
	var pair := OneOfInfo.measure(p[0], RevealKinds.ROLE, p[2], one, Teams.Kind.OUTSIDER)
	var ids := _reveal_ids(pair.false_versions())
	assert_eq(ids.size(), 2, "only the other Outsiders on the script")
	assert_has(ids, Roles.SAINT)
	assert_has(ids, Roles.DRUNK)

	var three: Array[PlayerState] = [p[3], p[1], p[0]]
	var four := OneOfInfo.measure(p[0], RevealKinds.ROLE, p[2], three, Teams.Kind.OUTSIDER)
	assert_eq(four.to_view()["among"], [&"p0", &"p1", &"p2", &"p3"], "more decoys, same shape")


func test_it_lib_08_identity_false_versions_can_be_any_other_role() -> void:
	# Ravenkeeper-style "X is the ___": a hexed player may be told a role from any team.
	var p := _with_butler()
	var info := IdentityInfo.measure(p[0], RevealKinds.ROLE, p[2])
	var ids := _reveal_ids(info.false_versions())
	assert_has(ids, Roles.IMP)
	assert_has(ids, Roles.WASHERWOMAN)
	assert_does_not_have(ids, Roles.BUTLER)


func test_it_lib_09_shows_fewer_players_when_there_is_no_decoy() -> void:
	var p := _start([Roles.LIBRARIAN, Roles.BUTLER])
	_act(p[0])
	var info := _told() as OneOfInfo
	assert_eq(info.among.size(), 1)
	assert_eq(info.among[0], p[1])
