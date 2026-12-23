extends GutTest
## IT-ROLEFILE: the role files in [constant RoleDef.FOLDER]. Other tests build their roles in code,
## so only these notice a missing or wrong file.

## Every role that isn't a Townsfolk (rules.md §7).
const OTHER_TEAMS: Dictionary[StringName, Teams.Kind] = {
	Roles.BUTLER: Teams.Kind.OUTSIDER,
	Roles.DRUNK: Teams.Kind.OUTSIDER,
	Roles.RECLUSE: Teams.Kind.OUTSIDER,
	Roles.SAINT: Teams.Kind.OUTSIDER,
	Roles.POISONER: Teams.Kind.MINION,
	Roles.SPY: Teams.Kind.MINION,
	Roles.SCARLET_WOMAN: Teams.Kind.MINION,
	Roles.BARON: Teams.Kind.MINION,
	Roles.IMP: Teams.Kind.DEMON,
}


func after_each() -> void:
	GameManager.reset()


func test_it_rolefile_01_every_role_file_matches_its_role() -> void:
	for id in Roles.ALL:
		var role := RoleDef.load_by_id(id)
		if role == null:
			fail_test("%s has no role file" % id)
			continue

		# ROLE_FORTUNE_TELLER -> "Fortune Teller" and FortuneTellerAbility
		var expected_name := String(id).trim_prefix("ROLE_").capitalize()
		var expected_ability := expected_name.replace(" ", "") + "Ability"

		assert_eq(role.id, id, "%s id" % id)
		assert_eq(role.display_name, expected_name, "%s name" % id)
		assert_eq(role.team, OTHER_TEAMS.get(id, Teams.Kind.TOWNSFOLK), "%s team" % id)
		assert_eq(_ability_class(role), expected_ability, "%s ability" % id)


func test_it_rolefile_02_same_role_file_gives_each_player_their_own_ability() -> void:
	var slayer := RoleDef.load_by_id(Roles.SLAYER)
	var roles: Array[RoleDef] = [slayer, slayer]
	GameManager.setup(roles)

	var players := GameManager.players
	assert_ne(
		players[0].ability, players[1].ability, "one Slayer's shot must not spend the other's"
	)
	assert_ne(players[0].ability, slayer.ability, "the file's own ability is never used in a game")
	assert_null(slayer.ability.me, "the loaded file must not remember a player")


func _ability_class(role: RoleDef) -> String:
	if role.ability == null:
		return "none"
	return (role.ability.get_script() as Script).get_global_name()
