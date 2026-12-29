class_name StorytellerTools
extends Control

## What the Storyteller needs only now and then, over the game: telling everyone something (ST-07),
## the phase lengths (ST-02), and ending the game (ST-09).

signal wanted(kind: StringName, data: Dictionary)
## The same, but only after "Are you sure?" (ST-14).
signal wanted_if_sure(question: String, yes: String, kind: StringName, data: Dictionary)

@export var panel: Control
## Holds a button for each of [Announcements].
@export var announcements: Container
@export var ending: Control
## Says why the game can't end right now.
@export var ending_hint: Label
@export var good_button: Button
@export var evil_button: Button
@export var lengths_button: Button
@export var back_button: Button


func _ready() -> void:
	for kind in Announcements.ALL:
		var button := Button.new()
		button.text = Messages.ANNOUNCEMENTS[kind]
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.pressed.connect(_on_announce.bind(kind))
		announcements.add_child(button)
	good_button.pressed.connect(_on_end.bind(Winners.GOOD))
	evil_button.pressed.connect(_on_end.bind(Winners.EVIL))
	back_button.pressed.connect(hide)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		hide()


func open() -> void:
	show()
	UiTween.appear(panel)
	back_button.grab_focus()


func update(view: GameView) -> void:
	ending.visible = view.winner() == Winners.NONE
	# The host takes one step at a time (ST-12)
	var is_asked := not view.question().is_empty()
	ending_hint.visible = is_asked
	good_button.disabled = is_asked
	evil_button.disabled = is_asked


func _on_announce(kind: StringName) -> void:
	hide()
	wanted.emit(RequestKinds.ANNOUNCE, {"announcement": kind})


func _on_end(winner: StringName) -> void:
	hide()
	var text := "End the game now? %s wins." % Wording.winner(winner).capitalize()
	wanted_if_sure.emit(text, "End the game", RequestKinds.DECLARE_WINNER, {"winner": winner})
