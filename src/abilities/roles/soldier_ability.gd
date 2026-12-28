class_name SoldierAbility
extends Ability

## The Soldier can't be killed by the Demon. Other deaths, such as an execution, still work.


func modify(_query: Query) -> void:
	var attack := _query as AttackQuery
	if attack != null and attack.target == self.me:
		attack.prevented = true
