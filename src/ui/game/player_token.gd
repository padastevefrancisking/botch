class_name PlayerToken
extends Button

## One player in a [PlayerTable].

## Longer names end in "...".
const NAME_WIDTH := 82.0
const DEAD_ALPHA := 0.6

@export var figure: LookFigure
@export var name_label: Label
## Empty unless we may know it.
@export var role_label: Label
## The most important of [member marks], in words.
@export var note_label: Label

## See [PlayerMarks].
var marks: Array[StringName] = []


## Shows [param player], one of [method GameView.players]. [param page] is their page in the
## Grimoire, and empty for everyone but the Storyteller. [param member] is null once they left.
func show_player(
	player: Dictionary, page: Dictionary, member: Member, new_marks: Array[StringName]
) -> void:
	_show_name(player["name"])
	# Whoever left still looks the same
	if member != null:
		figure.look = member.look
	figure.is_dead = not player["alive"]
	name_label.modulate.a = DEAD_ALPHA if figure.is_dead else 1.0

	_show_role(player, page)
	marks = new_marks
	note_label.text = PlayerMarks.note(marks)
	note_label.visible = note_label.text != ""
	var is_voting := marks.has(PlayerMarks.HAND_UP)
	note_label.theme_type_variation = &"Notice" if is_voting else &"Faint"

	# Everything, and the whole name
	var lines := [name_label.text, role_label.text, ", ".join(marks.map(PlayerMarks.words))]
	if marks.has(PlayerMarks.NOTE):
		lines.append("Note: %s" % page["note"])
	tooltip_text = "\n".join(lines.filter(func(line: String) -> bool: return line != ""))


## Our own name has another colour, so we find ourselves quickly.
func show_as_me(is_me: bool) -> void:
	name_label.theme_type_variation = &"Notice" if is_me else &""


func _show_name(text: String) -> void:
	name_label.text = text
	var font := name_label.get_theme_font("font")
	var font_size := name_label.get_theme_font_size("font_size")
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	name_label.custom_minimum_size.x = minf(ceilf(width), NAME_WIDTH)


## After the game, the role they started with, even if they changed (ST-15). Until then, their page
## says what they are now. What they believe differs only for the Drunk.
func _show_role(player: Dictionary, page: Dictionary) -> void:
	var now: StringName = page.get("role_id", &"")
	var believed_id: StringName = page.get("believed_id", &"")
	var role_id: StringName = player["role"] if player["role"] != &"" else now
	role_label.visible = role_id != &""
	role_label.text = ""
	if role_id == &"":
		return

	var role := RoleDef.load_by_id(role_id)
	role_label.text = role.display_name
	role_label.theme_type_variation = &"Error" if Teams.is_evil(role.team) else &"Notice"
	if believed_id != now:
		role_label.text += " (%s)" % RoleDef.load_by_id(believed_id).display_name
