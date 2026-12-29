class_name PlayerList
extends PlayerTable

## The players below each other, for everyone but the Storyteller. It leaves most of the
## screen free.


func _place_tokens() -> void:
	var y := 0.0
	for row: PlayerRow in get_children():
		row.seat_label.text = "%d." % (row.get_index() + 1)
		row.position = Vector2(0, y)
		row.size = Vector2(size.x, row.get_combined_minimum_size().y)
		y += row.size.y
	custom_minimum_size.y = y
