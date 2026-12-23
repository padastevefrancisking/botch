class_name Seating
extends RefCounted

## Who sits next to whom. Seats go in a circle, and players out of play are skipped.


## The closest player in play on each side of [param player]. If only one other is left, they are
## listed once.
static func living_neighbours(
	players: Array[PlayerState], player: PlayerState
) -> Array[PlayerState]:
	var ring := players.duplicate()
	var out: Array[PlayerState] = []
	var start := ring.find(player)

	if start == -1:
		return out

	# Walk around the circle each way until someone is in play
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


## How many neighbouring pairs are both in [param matching]. One player can be in two pairs.
static func count_pairs(players: Array[PlayerState], matching: Array[PlayerState]) -> int:
	var ring := players.filter(func(p: PlayerState) -> bool: return p.is_in_play())
	var size := ring.size()

	# With 3 or more, the last player also sits next to the first. Two players are one pair, not two
	var last := size if size > 2 else size - 1

	var pairs := 0
	for i in last:
		if matching.has(ring[i]) and matching.has(ring[posmod(i + 1, size)]):
			pairs += 1

	return pairs
