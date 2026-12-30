class_name ConfirmPanel
extends Control

## Asks "Are you sure?" over the current screen (ST-14), or which of two things to do.

@export var panel: Control
@export var question: Label
@export var yes_button: Button
@export var no_button: Button

var _on_yes: Callable
var _on_no: Callable
var _is_possible: Callable


func _ready() -> void:
	yes_button.pressed.connect(_answer.bind(true))
	no_button.pressed.connect(_answer.bind(false))


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		hide()


## Calls [param on_yes] if they agree. [param yes_text] names what will happen, such as "Leave".
## With [param is_possible], [method refresh] closes the question once that returns false.
func ask(text: String, yes_text: String, on_yes: Callable, is_possible := Callable()) -> void:
	question.text = text
	yes_button.text = yes_text
	no_button.text = "Cancel"
	_on_yes = on_yes
	_on_no = Callable()
	_is_possible = is_possible
	show()
	UiTween.appear(panel)
	no_button.grab_focus()


## Like [method ask], but the other button does something too. Escape still does nothing.
func choose(
	text: String, yes_text: String, on_yes: Callable, no_text: String, on_no: Callable
) -> void:
	ask(text, yes_text, on_yes)
	no_button.text = no_text
	_on_no = on_no
	yes_button.grab_focus()


## Call it when the game changed.
func refresh() -> void:
	if visible and _is_possible.is_valid() and not _is_possible.call():
		hide()


func _answer(is_yes: bool) -> void:
	hide()
	if is_yes:
		_on_yes.call()
	elif _on_no.is_valid():
		_on_no.call()
