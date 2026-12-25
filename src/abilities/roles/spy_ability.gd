class_name SpyAbility
extends Ability

## The Spy sees the Grimoire each night, and might register as a good role, even when dead.


func gives_info() -> bool:
	return true


## Only so they still register when dead. A dead Spy doesn't wake to see the Grimoire.
func works_when_dead() -> bool:
	return true


func act(_target: Array[PlayerState]) -> void:
	GameManager.tell(GrimoireForm.new(self.me))


func modify(_query: Query) -> void:
	var seen := _query as ApparentRoleQuery
	if seen == null or seen.subject != self.me:
		return

	# "Might": the Storyteller may also leave them as the Spy, which is the default
	var options: Array[RoleDef] = [self.me.role]
	options.append_array(
		GameManager.script_roles.filter(func(r: RoleDef) -> bool: return not Teams.is_evil(r.team))
	)

	var chosen: RoleDef = GameManager.choose(options, ChoiceReasons.SPY_MISREGISTER, seen.to_view())
	seen.appear_as(chosen)
