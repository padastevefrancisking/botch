class_name RecluseAbility
extends Ability


func works_when_dead() -> bool:
	return true


func modify(_query: Query) -> void:
	var seen := _query as ApparentRoleQuery
	if seen == null or seen.subject != self.me:
		return

	var options: Array[RoleDef] = [self.me.role]
	options.append_array(
		GameManager.script_roles.filter(func(r: RoleDef) -> bool: return Teams.is_evil(r.team))
	)

	var chosen: RoleDef = GameManager.choose(options, ChoiceReasons.RECLUSE_MISREGISTER)
	seen.appear_as(chosen)
