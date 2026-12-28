class_name MayorAbility
extends Ability

## Good wins if the day ends with 3 players alive and no execution. If the Mayor would die at night,
## the Storyteller may kill another player instead.


func modify(_query: Query) -> void:
	var attack := _query as AttackQuery
	_redirect(attack)


func check_win(context: WinContext) -> StringName:
	# Only at the end of a day without an execution, and only while the Mayor is alive
	var day_end := context as DayEndContext
	if day_end == null or day_end.executed_today or not self.me.is_in_play():
		return Winners.NONE

	var living := GameManager.players.filter(func(p: PlayerState) -> bool: return p.is_in_play())
	return Winners.GOOD if living.size() == 3 else Winners.NONE


## Lets the Storyteller choose who dies when the Demon attacks the Mayor.
func _redirect(attack: AttackQuery) -> void:
	if attack == null or attack.target != self.me:
		return

	# The Mayor comes first, so letting them die is an option and the default. A dead player is an
	# option too: then nobody dies
	var options: Array[PlayerState] = [self.me]
	options.append_array(
		GameManager.players.filter(
			func(p: PlayerState) -> bool: return p != self.me and not p.departed
		)
	)

	var chosen: PlayerState = GameManager.choose(
		options, ChoiceReasons.MAYOR_REDIRECT, {"about": self.me.id}
	)
	if chosen != self.me:
		attack.redirected_to = chosen
