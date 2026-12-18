class_name WinCheck
extends RefCounted


static func check(players: Array[PlayerState]) -> StringName:
	var imp_in_play := false
	var living := 0

	for p in players:
		if p.is_in_play():
			living += 1
			if p.role.team == Teams.Kind.DEMON:
				imp_in_play = true

	if not imp_in_play:
		return Winners.GOOD
	if living <= 2:
		return Winners.EVIL
	return Winners.NONE
