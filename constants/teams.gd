class_name Teams
extends RefCounted

## The team a role belongs to. Townsfolk and Outsiders are good, Minions and Demons are evil.

enum Kind { TOWNSFOLK, OUTSIDER, MINION, DEMON }

## Every team, good ones first.
const ALL: Array[Kind] = [Kind.TOWNSFOLK, Kind.OUTSIDER, Kind.MINION, Kind.DEMON]


static func is_evil(kind: Kind) -> bool:
	return kind == Kind.MINION or kind == Kind.DEMON


static func get_id(kind: Kind) -> StringName:
	var out := "TEAM_" + String(Kind.find_key(kind))
	return StringName(out.to_upper())
