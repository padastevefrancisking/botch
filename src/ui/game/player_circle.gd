class_name PlayerCircle
extends PlayerTable

## The players around the table, for the Storyteller. It has room for everyone's role and statuses,
## and shows who sits next to whom.

## How far apart two players next to each other may sit.
const MAX_GAP := 130.0


## Sits everyone clockwise, starting at the top left: a row at the top and one at the bottom, and up
## to three on each side.
func _place_tokens() -> void:
	var count := get_child_count()
	if count == 0:
		return

	var on_side := 1
	if count > 10:
		on_side = 3
	elif count > 6:
		on_side = 2
	var on_top := ceili((count - on_side * 2) / 2.0)
	var on_bottom := count - on_side * 2 - on_top

	var token_size := (get_child(0) as Control).get_combined_minimum_size()
	var row_gap := (size.y - token_size.y) / (on_side + 1)
	var spots: Array[Vector2] = []
	for x in _spread(on_top, token_size.x):
		spots.append(Vector2(x, 0))
	for i in on_side:
		spots.append(Vector2(size.x - token_size.x, row_gap * (i + 1)))
	var bottom := _spread(on_bottom, token_size.x)
	bottom.reverse()
	for x in bottom:
		spots.append(Vector2(x, size.y - token_size.y))
	for i in on_side:
		spots.append(Vector2(0, row_gap * (on_side - i)))

	for i in count:
		var child: Control = get_child(i)
		child.size = token_size
		child.position = spots[i].floor()


## Where [param count] tokens in one row start, centred.
func _spread(count: int, width: float) -> Array[float]:
	var gap := minf(MAX_GAP, (size.x - width) / maxf(count - 1, 1))
	var out: Array[float] = []
	for i in count:
		out.append((size.x - width) / 2 + (i - (count - 1) / 2.0) * gap)
	return out
