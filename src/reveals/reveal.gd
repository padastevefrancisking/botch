@abstract class_name Reveal
extends RefCounted

## What some info says about a player: a role, a team or a side. See [RevealKinds].

@abstract func kind() -> StringName

## Stable id of what is being revealed. It may be a role, team, or alignment.
@abstract func id() -> StringName

## Other reveals of the same kind. The Storyteller picks from these for false info.
@abstract func alternatives() -> Array[Reveal]

## Whether how a player looks ([param seen]) fits this reveal.
@abstract func fits(seen: ApparentRoleQuery) -> bool


## Whether [param player] looks like this to [param viewer]. Asks again each time, and the
## Storyteller may answer differently for the Recluse and Spy. [param beside] is who they are looked
## at together with, if anyone.
func matches(player: PlayerState, viewer: PlayerState, beside: PlayerState = null) -> bool:
	var query := ApparentRoleQuery.new(player, viewer)
	query.reveal = self
	query.beside = beside
	return fits(GameManager.ask(query))


## The reveal of [param p_kind] that [param player] shows to [param viewer].
## Used to build "X is the ___" info.
static func of(p_kind: StringName, player: PlayerState, viewer: PlayerState) -> Reveal:
	var seen := GameManager.ask(ApparentRoleQuery.new(player, viewer)) as ApparentRoleQuery

	match p_kind:
		RevealKinds.ROLE:
			return RoleReveal.new(seen.role_id)
		RevealKinds.TEAM:
			return TeamReveal.new(seen.team)
	return AlignmentReveal.new(seen.is_evil)


func equals(other: Reveal) -> bool:
	return other != null and kind() == other.kind() and id() == other.id()


func is_in(reveals: Array[Reveal]) -> bool:
	return reveals.any(func(r: Reveal) -> bool: return equals(r))
