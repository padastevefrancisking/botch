class_name NightOrder
extends RefCounted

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

static func wake_list(
	players: Array[PlayerState],
	first_night: bool
) -> Array[PlayerState]:
	var order := FIRST_NIGHT if first_night else OTHER_NIGHTS

	var out: Array[PlayerState] = []
	for role_id in order:
		for p in players:
			if p.shown_role.id == role_id and p.is_in_play():
				if not out.has(p):
					out.append(p)
				break

	return out
