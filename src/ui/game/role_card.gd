class_name RoleCard
extends Control

## Tells a player their role and what it does. Stays closed unless they open it, so nobody next to
## them reads it by accident.

const REVEAL_SECONDS := 0.9

@export var panel: Control
@export var role_label: Label
@export var team_label: Label
@export var description_label: Label
@export var hide_button: Button
## Lies over the card, and burns away.
@export var cover: ColorRect


func _ready() -> void:
	hide_button.pressed.connect(hide)


## [param role] is the one they think they have (RULE-08).
func open(role: RoleDef) -> void:
	role_label.text = "You are the %s" % role.display_name
	var side := "evil" if Teams.is_evil(role.team) else "good"
	team_label.text = "%s, %s" % [Messages.team_name(role.team), side]
	description_label.text = role.description
	show()
	UiTween.play_shader(cover, REVEAL_SECONDS)
