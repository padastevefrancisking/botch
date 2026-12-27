class_name MemberRow
extends Button

## One person in a [MemberList].

@export var seat_label: Label
@export var figure: LookFigure
@export var name_label: Label
## Such as "you, host".
@export var tags_label: Label
@export var role_label: Label
@export var up_button: Button
@export var down_button: Button


## [param seat] is their number at the table, or 0 if they don't play. [param role_name] is empty
## unless we may know it.
func show_member(member: Member, tags: PackedStringArray, seat: int, role_name: String) -> void:
	seat_label.text = "%d." % seat
	seat_label.visible = seat > 0
	figure.look = member.look
	figure.effect = LookFigure.Effect.NONE if member.is_online else LookFigure.Effect.GREY
	name_label.text = member.display_name
	tags_label.text = ", ".join(tags)
	role_label.text = role_name


## The buttons that move them one seat, for the Storyteller.
func show_moves(is_shown: bool, can_go_up: bool, can_go_down: bool) -> void:
	up_button.visible = is_shown
	down_button.visible = is_shown
	up_button.disabled = not can_go_up
	down_button.disabled = not can_go_down
