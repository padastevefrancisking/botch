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
	Roles.SCARLET_WOMAN,
	Roles.IMP,
	Roles.RAVENKEEPER,
	Roles.UNDERTAKER,
	Roles.EMPATH,
	Roles.FORTUNE_TELLER,
	Roles.BUTLER
]


## The players who wake, in order. Uses the role they think they have, so a Drunk wakes too.
static func wake_list(players: Array[PlayerState], first_night: bool) -> Array[PlayerState]:
	var order := FIRST_NIGHT if first_night else OTHER_NIGHTS

	var out: Array[PlayerState] = []
	for role_id in order:
		for p in players:
			if p.shown_role.id == role_id and _wakes(p):
				if not out.has(p):
					out.append(p)
				break

	return out


## Dead players stay asleep unless their ability wakes them (rules.md §8), as for a
## Ravenkeeper who died tonight.
## Departed players never wake.
static func _wakes(p: PlayerState) -> bool:
	if p.departed:
		return false
	return p.alive or (p.ability != null and p.ability.wakes_when_dead())
