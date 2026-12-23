class_name GrimoireEntry
extends RefCounted

## One player's page in the Grimoire. A copy, so it doesn't change after it's shown.

var player: PlayerState
var role_id: StringName
## The role they think they have. Different from [member role_id] only for the Drunk.
var believed_id: StringName
var alive: bool
## The [Statuses] ids they have, including reminders such as the red herring.
var statuses: Array[StringName] = []


func _init(p_player: PlayerState) -> void:
	self.player = p_player
	self.role_id = p_player.role.id
	self.believed_id = p_player.shown_role.id
	self.alive = p_player.alive

	# A removed status stays in the dictionary as false, so keep only the ones that are on
	for status in p_player.statuses:
		if p_player.has_status(status):
			self.statuses.append(status)


func to_view() -> Dictionary:
	return {
		"player": self.player.id,
		"role_id": self.role_id,
		"believed_id": self.believed_id,
		"alive": self.alive,
		"statuses": self.statuses,
	}
