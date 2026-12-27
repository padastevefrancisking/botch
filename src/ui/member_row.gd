class_name MemberRow
extends Button

## One person in a [MemberList].

@export var seat_label: Label
@export var name_label: Label
## Such as "you, host".
@export var tags_label: Label
@export var role_label: Label


## [param seat] is their number at the table, or 0 if they don't play. [param role_name] is empty
## unless we may know it.
func show_member(member: Member, tags: PackedStringArray, seat: int, role_name: String) -> void:
	seat_label.text = "%d." % seat
	seat_label.visible = seat > 0
	name_label.text = member.display_name
	tags_label.text = ", ".join(tags)
	role_label.text = role_name
