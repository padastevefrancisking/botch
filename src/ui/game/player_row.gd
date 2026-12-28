class_name PlayerRow
extends PlayerToken

## One player in the [PlayerList].

## The last one sits next to the first.
@export var seat_label: Label


## Once a role is revealed, the game is over, and the role takes the place of the note.
func show_player(
	player: Dictionary, page: Dictionary, member: Member, new_marks: Array[StringName]
) -> void:
	super(player, page, member, new_marks)
	if role_label.visible:
		note_label.hide()
