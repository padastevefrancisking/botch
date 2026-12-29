class_name NoteEdit
extends LineEdit

## The Storyteller's note about one player (ST-01). Saved once they press Enter or click elsewhere.

signal written(player_id: StringName, text: String)

var _player_id: StringName
## The text as the host knows it.
var _saved := ""


func _ready() -> void:
	max_length = RoomLimits.NOTE_LENGTH
	text_submitted.connect(release_focus.unbind(1))
	focus_exited.connect(_save)


func show_note(player_id: StringName, player_name: String, note: String) -> void:
	if player_id != _player_id:
		_save()
		release_focus()
	_player_id = player_id
	_saved = note
	placeholder_text = "Write a note about %s" % player_name
	# Not while they are typing in it
	if not has_focus():
		text = note


## Later, because we may be here in the middle of showing something else.
func _save() -> void:
	if _player_id != &"" and text.strip_edges() != _saved:
		written.emit.call_deferred(_player_id, text)
