class_name LogPanel
extends Overlay

## Everything that happened in this game, as far as we may know it (ST-10).

@export var text: RichTextLabel

var _lines: Array[Dictionary] = []


## A new game.
func clear() -> void:
	_lines.clear()
	text.clear()
	hide()


## Starts at the end, where the newest is.
func open() -> void:
	super()
	_scroll_to_end()


func update(view: GameView, my_id: StringName) -> void:
	var lines := LogWording.lines(view, my_id)
	if lines.is_empty():
		lines.append({"text": "Nothing has happened yet.", "look": LogWording.SECRET})
	if lines == _lines:
		return

	# Whoever is reading something older stays there
	var bar := text.get_v_scroll_bar()
	var is_at_end := bar.value + bar.page >= bar.max_value - 1.0
	_lines = lines
	_write()
	if is_at_end:
		_scroll_to_end()


## Added as plain text, so nobody's name can change how it looks.
func _write() -> void:
	text.clear()
	for i in _lines.size():
		var look: StringName = _lines[i]["look"]
		if i > 0:
			text.newline()
		text.push_color(get_theme_color(&"font_color", look))
		# The others have the usual font, which the theme doesn't name for them
		if look == LogWording.PART:
			text.push_font(get_theme_font(&"font", look), get_theme_font_size(&"font_size", look))
		text.add_text(_lines[i]["text"])
		text.pop_all()


## Next frame, once the new lines have their place.
func _scroll_to_end() -> void:
	await get_tree().process_frame
	text.scroll_to_line(text.get_line_count() - 1)
