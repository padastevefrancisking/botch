class_name MayorAbility
extends Ability


func modify(_query: Query) -> void:
	var attack := _query as AttackQuery
	_redirect(attack)

	var day_end := _query as DayEndQuery
	_win(day_end)


func _redirect(attack: AttackQuery) -> void:
	if attack == null or attack.target != self.me:
		return

	var options: Array[PlayerState] = [self.me]
	options.append_array(
		GameManager.players.filter(
			func(p: PlayerState) -> bool: return p != self.me and p.is_in_play()
		)
	)

	var chosen: PlayerState = GameManager.choose(options, ChoiceReasons.MAYOR_REDIRECT)
	if chosen != self.me:
		attack.redirected_to = chosen


func _win(day_end: DayEndQuery) -> void:
	if day_end == null or day_end.execution_occured:
		return

	var living := GameManager.players.filter(func(p: PlayerState) -> bool: return p.is_in_play())
	if living.size() == 3:
		day_end.winner = Winners.GOOD
