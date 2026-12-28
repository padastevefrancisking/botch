class_name WinCheck
extends RefCounted

## Decides who has won. [method GameManager.check_win] acts on the answer.


## Returns the [Winners] id of the winning side, or [constant Winners.NONE] if the game goes on.
## [param context] says what just happened, for roles with their own win rule.
static func check(
	players: Array[PlayerState], context: WinContext = WinContext.new()
) -> StringName:
	# A role's own rule comes before the general ones. A poisoned ability doesn't work
	for p in players:
		if p.departed or p.has_status(Statuses.POISONED):
			continue

		var by_role := p.ability.check_win(context)
		if by_role != Winners.NONE:
			return by_role

	# Count who is left, and whether a real Demon is among them
	var imp_in_play := false
	var living := 0

	for p in players:
		if p.is_in_play():
			living += 1
			if p.role.team == Teams.Kind.DEMON:
				imp_in_play = true

	# Good is checked first, so good wins if both sides would
	if not imp_in_play:
		return Winners.GOOD
	if living <= 2:
		return Winners.EVIL
	return Winners.NONE
