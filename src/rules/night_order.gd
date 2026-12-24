class_name NightOrder
extends RefCounted

## Who wakes each night, and in what order (rules.md §8).

const FIRST_NIGHT: Array[StringName] = [
	Roles.POISONER,
	Roles.SPY,
	Roles.WASHERWOMAN,
	Roles.LIBRARIAN,
	Roles.INVESTIGATOR,
	Roles.CHEF,
	Roles.EMPATH,
	Roles.FORTUNE_TELLER,
	Roles.BUTLER
]

const OTHER_NIGHTS: Array[StringName] = [
	Roles.POISONER,
	Roles.MONK,
	Roles.SPY,
	Roles.IMP,
	Roles.RAVENKEEPER,
	Roles.UNDERTAKER,
	Roles.EMPATH,
	Roles.FORTUNE_TELLER,
	Roles.BUTLER
]


## The players who would wake if the night started now, in order. [Night] asks again at each turn,
## because it can change during the night.
static func wake_list(players: Array[PlayerState], first_night: bool) -> Array[PlayerState]:
	var out: Array[PlayerState] = []
	for role_id in FIRST_NIGHT if first_night else OTHER_NIGHTS:
		var player := who_wakes(players, role_id)
		if player != null:
			out.append(player)
	return out


## Who wakes at [param role_id]'s turn, or null. Uses the role they think they have, so a Drunk
## wakes too.
static func who_wakes(players: Array[PlayerState], role_id: StringName) -> PlayerState:
	for p in players:
		if p.shown_role.id == role_id and not p.departed and p.ability.wakes():
			return p
	return null
