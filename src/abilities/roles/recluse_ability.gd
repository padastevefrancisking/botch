class_name RecluseAbility
extends Ability

## The Recluse is good, but might register as a Minion or the Demon, even when dead.


func works_when_dead() -> bool:
	return true


func modify(_query: Query) -> void:
	var seen := _query as ApparentRoleQuery
	if seen == null or seen.subject != self.me:
		return

	# "Might": the Storyteller may also leave them as the Recluse, which is the default
	var options: Array[RoleDef] = [self.me.role]
	options.append_array(
		GameManager.script_roles.filter(func(r: RoleDef) -> bool: return Teams.is_evil(r.team))
	)

	var chosen: RoleDef = GameManager.choose(
		options, ChoiceReasons.RECLUSE_MISREGISTER, seen.to_view()
	)
	seen.appear_as(chosen)
