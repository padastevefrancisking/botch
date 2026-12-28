class_name GrimoireForm
extends InfoForm

## The Grimoire as the Spy will see it. It shows real roles, not what players register as. A
## poisoned Spy may be shown wrong roles.

var entries: Array[GrimoireEntry] = []


func _init(p_receiver: PlayerState) -> void:
	super(p_receiver)
	pick_default()


## Shows [param player] as [param role_id]. Doesn't check it: [method is_valid] does.
func pick(player: PlayerState, role_id: StringName) -> void:
	for e in self.entries:
		if e.player == player:
			e.role_id = role_id
			e.believed_id = role_id


func pick_default() -> void:
	self.entries.clear()
	for p in GameManager.players:
		var entry := GrimoireEntry.new(p)

		# The receiver must not learn from their own page that they're poisoned
		if p == self.receiver:
			entry.statuses.erase(Statuses.POISONED)

		self.entries.append(entry)


func kind() -> StringName:
	return InfoKinds.GRIMOIRE


func needs_storyteller() -> bool:
	return self._poisoned


func is_true() -> bool:
	return self.entries.all(func(e: GrimoireEntry) -> bool: return e.role_id == e.player.role.id)


func options_view() -> Dictionary:
	return {"roles": GameManager.script_roles.map(func(r: RoleDef) -> StringName: return r.id)}


## An answer has a role id for each player who should look different, by player id.
func take(answer: Variant) -> bool:
	if not answer is Dictionary:
		return false

	for id: Variant in answer:
		if not Answers.is_text(id) or not Answers.is_text(answer[id]):
			return false
		var player := GameManager.player_by_id(StringName(id))
		if player == null:
			return false
		pick(player, StringName(answer[id]))
	return true


func to_info() -> Info:
	return GrimoireInfo.new(self.receiver, self.entries)


func _is_on_offer() -> bool:
	for e in self.entries:
		# A wrong role on the receiver's own page would give the poison away
		if e.player == self.receiver and e.role_id != self.receiver.role.id:
			return false

		# Only roles from this game's script make a believable lie
		if GameManager.script_role(e.role_id) == null:
			return false
	return true
