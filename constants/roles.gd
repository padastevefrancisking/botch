class_name Roles
extends RefCounted

## Every role id. The script, night order and role data refer to roles by these.

## Names without the ROLE_ prefix, used by [method RoleDef.load_all] to find the role files.
const ALL: Array[StringName] = [
	&"WASHERWOMAN",
	&"LIBRARIAN",
	&"INVESTIGATOR",
	&"CHEF",
	&"EMPATH",
	&"FORTUNE_TELLER",
	&"UNDERTAKER",
	&"MONK",
	&"RAVENKEEPER",
	&"VIRGIN",
	&"SLAYER",
	&"SOLDIER",
	&"MAYOR",
	&"BUTLER",
	&"DRUNK",
	&"RECLUSE",
	&"SAINT",
	&"POISONER",
	&"SPY",
	&"SCARLET_WOMAN",
	&"BARON",
	&"IMP"
]

const WASHERWOMAN: StringName = &"ROLE_WASHERWOMAN"
const LIBRARIAN: StringName = &"ROLE_LIBRARIAN"
const INVESTIGATOR: StringName = &"ROLE_INVESTIGATOR"
const CHEF: StringName = &"ROLE_CHEF"
const EMPATH: StringName = &"ROLE_EMPATH"
const FORTUNE_TELLER: StringName = &"ROLE_FORTUNE_TELLER"
const UNDERTAKER: StringName = &"ROLE_UNDERTAKER"
const MONK: StringName = &"ROLE_MONK"
const RAVENKEEPER: StringName = &"ROLE_RAVENKEEPER"
const VIRGIN: StringName = &"ROLE_VIRGIN"
const SLAYER: StringName = &"ROLE_SLAYER"
const SOLDIER: StringName = &"ROLE_SOLDIER"
const MAYOR: StringName = &"ROLE_MAYOR"

const BUTLER: StringName = &"ROLE_BUTLER"
const DRUNK: StringName = &"ROLE_DRUNK"
const RECLUSE: StringName = &"ROLE_RECLUSE"
const SAINT: StringName = &"ROLE_SAINT"

const POISONER: StringName = &"ROLE_POISONER"
const SPY: StringName = &"ROLE_SPY"
const SCARLET_WOMAN: StringName = &"ROLE_SCARLET_WOMAN"
const BARON: StringName = &"ROLE_BARON"

const IMP: StringName = &"ROLE_IMP"
