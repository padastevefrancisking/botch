class_name Bag
extends RefCounted

## The rules for the set of roles a game is played with (RULE-02 to RULE-07).


## How many roles of each team [param player_count] players need, by [enum Teams.Kind], once the
## [param roles] picked so far have changed it, as the Baron does. Empty if a game can't have that
## many players.
static func counts_for(player_count: int, roles: Array[RoleDef]) -> Dictionary[Teams.Kind, int]:
	if not Distribution.DISTRIBUTION_BY_PLAYER.has(player_count):
		return {}

	var extra := 0
	for r in roles:
		extra += r.ability.extra_outsiders()

	# Each extra Outsider replaces a Townsfolk, so the total stays the same
	var row: Dictionary = Distribution.DISTRIBUTION_BY_PLAYER[player_count]
	return {
		Teams.Kind.TOWNSFOLK: row[Distribution.TOWNSFOLK_KEY] - extra,
		Teams.Kind.OUTSIDER: row[Distribution.OUTSIDER_KEY] + extra,
		Teams.Kind.MINION: row[Distribution.MINION_KEY],
		Teams.Kind.DEMON: row[Distribution.DEMON_KEY],
	}


## Whether [param roles] can be dealt: one per player, no duplicates, and the right number of each
## team.
static func is_valid(roles: Array[RoleDef]) -> bool:
	var needed := counts_for(roles.size(), roles)
	if needed.is_empty():
		return false

	var seen: Array[StringName] = []
	for r in roles:
		if seen.has(r.id):
			return false
		seen.append(r.id)
		needed[r.team] -= 1

	# Nothing missing and nothing left over
	return needed.values().all(func(left: int) -> bool: return left == 0)


## A random set of roles from [param script] that [param player_count] players can be dealt.
## Empty if a game can't have that many players.
static func random(player_count: int, script: Array[RoleDef]) -> Array[RoleDef]:
	var pool := script.duplicate()
	pool.shuffle()

	# Evil teams first, because the Baron changes how many of the good ones are needed
	var teams := Teams.ALL.duplicate()
	teams.reverse()

	var out: Array[RoleDef] = []
	for team in teams:
		var count: int = counts_for(player_count, out).get(team, 0)
		var in_team := pool.filter(func(r: RoleDef) -> bool: return r.team == team)
		out.append_array(in_team.slice(0, count))
	return out
