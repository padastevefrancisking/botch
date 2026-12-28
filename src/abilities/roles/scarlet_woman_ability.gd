class_name ScarletWomanAbility
extends Ability

## If the Demon dies while 5 or more players are alive, the Scarlet Woman becomes the Demon.

## How many must still be alive after the Demon's death: 5 before it.
const LIVING_NEEDED := 4


func modify(_query: Query) -> void:
	var succession := _query as HeirQuery
	if succession == null:
		return

	# Asked after the Demon died, so the Demon isn't counted
	var living := GameManager.players.filter(func(p: PlayerState) -> bool: return p.is_in_play())
	if living.size() >= self.LIVING_NEEDED:
		succession.heir = self.me
