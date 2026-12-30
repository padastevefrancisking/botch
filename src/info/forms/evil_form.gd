class_name EvilForm
extends InfoForm

## What an evil player learns on the first night. Who is evil is always the truth. The Storyteller
## only picks the Demon's bluffs.

const BLUFFS := 3

var bluffs: Array[RoleDef] = []


func _init(p_receiver: PlayerState) -> void:
	super(p_receiver)
	pick_default()


## The good roles that aren't in play. The role of someone who left still is.
func options() -> Array[RoleDef]:
	var in_play := GameManager.players.map(func(p: PlayerState) -> StringName: return p.role.id)
	return GameManager.script_roles.filter(
		func(r: RoleDef) -> bool: return not Teams.is_evil(r.team) and r.id not in in_play
	)


## Gives the Demon [param p_bluffs]. Doesn't check them: [method is_valid] does.
func pick(p_bluffs: Array[RoleDef]) -> void:
	self.bluffs = p_bluffs


func pick_default() -> void:
	self.bluffs = options().slice(0, BLUFFS) if _is_demon() else ([] as Array[RoleDef])


func kind() -> StringName:
	return InfoKinds.EVIL


func needs_storyteller() -> bool:
	return _is_demon()


func is_true() -> bool:
	return true


## A Minion's info is always the same, and everyone waits for the game to start anyway.
func needs_confirming() -> bool:
	return needs_storyteller()


func options_view() -> Dictionary:
	return {"bluffs": options().map(func(r: RoleDef) -> StringName: return r.id)}


## An answer is a list of role ids.
func take(answer: Variant) -> bool:
	if not answer is Array:
		return false

	var chosen: Array[RoleDef] = []
	for id: Variant in answer:
		chosen.append(GameManager.script_role(StringName(id)) if Answers.is_text(id) else null)
	pick(chosen)
	return true


func to_info() -> Info:
	var demon: PlayerState = _evil(Teams.Kind.DEMON).front()
	return EvilInfo.new(self.receiver, demon, _evil(Teams.Kind.MINION), self.bluffs)


func _is_on_offer() -> bool:
	if not _is_demon():
		return self.bluffs.is_empty()

	var allowed := options()
	return (
		self.bluffs.size() == BLUFFS
		and self.bluffs.all(
			func(r: RoleDef) -> bool: return allowed.has(r) and self.bluffs.count(r) == 1
		)
	)


func _is_demon() -> bool:
	return self.receiver.role.team == Teams.Kind.DEMON


## Everyone on [param team] except the receiver, unless they're the Demon. Not those who left, as
## that doesn't reveal their role (RULE-40).
func _evil(team: Teams.Kind) -> Array[PlayerState]:
	return GameManager.players.filter(
		func(p: PlayerState) -> bool:
			return (
				p.role.team == team
				and not p.departed
				and (p != self.receiver or team == Teams.Kind.DEMON)
			)
	)
