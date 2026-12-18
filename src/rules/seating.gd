class_name Seating
extends RefCounted


static func living_neighbours(
	players: Array[PlayerState], player: PlayerState
) -> Array[PlayerState]:
	var ring := players.duplicate()
	var out: Array[PlayerState] = []
	var start := ring.find(player)

	if start == -1:
		return out

	var directions := [-1, 1]
	for direction in directions:
		var sz = ring.size()
		for i in range(1, sz):
			var idx := posmod(direction * i + start, sz)
			var p: PlayerState = ring[idx]

			if p.is_in_play():
				if not out.has(p):
					out.append(p)
				break

	return out
