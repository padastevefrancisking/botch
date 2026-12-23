class_name RoleReveal
extends Reveal

## A particular role.

var role_id: StringName


func _init(p_role_id: StringName) -> void:
	self.role_id = p_role_id


func kind() -> StringName:
	return RevealKinds.ROLE


func id() -> StringName:
	return self.role_id


func alternatives() -> Array[Reveal]:
	var out: Array[Reveal] = []
	for role in GameManager.script_roles:
		if role.id != role_id:
			var rv := RoleReveal.new(role.id)
			out.append(rv)
	return out


func fits(seen: ApparentRoleQuery) -> bool:
	return self.role_id == seen.role_id
