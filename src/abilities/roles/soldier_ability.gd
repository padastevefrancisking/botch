class_name SoldierAbility
extends Ability


func modify(_query: Query) -> void:
	var attack := _query as AttackQuery
	if attack != null and attack.target == self.me:
		attack.prevented = true
