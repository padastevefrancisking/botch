class_name TeamReveal
extends Reveal

## A team, such as Minion.

var team: Teams.Kind


func _init(p_team: Teams.Kind) -> void:
	self.team = p_team


func kind() -> StringName:
	return RevealKinds.TEAM


func id() -> StringName:
	return Teams.get_id(team)


func alternatives() -> Array[Reveal]:
	var out: Array[Reveal] = []
	for t in Teams.Kind.values():
		if team != t:
			var rv := TeamReveal.new(t)
			out.append(rv)
	return out


func fits(seen: ApparentRoleQuery) -> bool:
	return self.team == seen.team
