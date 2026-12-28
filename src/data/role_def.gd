class_name RoleDef
extends Resource

## What a role is: its name, team and ability. One .tres file per role, shared by all games.

const FOLDER := "res://src/data/roles/"

@export var id: StringName
@export var display_name: String
@export var team: Teams.Kind
## What it does, told to the player who has it.
@export_multiline var description: String
## The original. Players get a copy, so never change this one.
@export var ability: Ability


## Loads the file named after [param role_id], such as fortune_teller.tres.
static func load_by_id(role_id: StringName) -> RoleDef:
	var file := String(role_id).trim_prefix("ROLE_").to_lower()
	return load(FOLDER + file + ".tres") as RoleDef


static func load_all() -> Array[RoleDef]:
	var out: Array[RoleDef] = []
	for r in Roles.ALL:
		out.append(load_by_id(r))
	return out


## Every parameter has a default so Godot can call [code]_init()[/code] when loading a .tres.
func _init(
	p_id: StringName = &"",
	p_name: String = "",
	p_team: Teams.Kind = Teams.Kind.TOWNSFOLK,
	p_ability: Ability = null
) -> void:
	self.id = p_id
	self.display_name = p_name
	self.team = p_team
	self.ability = p_ability
