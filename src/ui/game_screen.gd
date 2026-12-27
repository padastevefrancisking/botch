class_name GameScreen
extends Control

## Stands in for the real player and Storyteller screens until they're built. Shows our role
## (LOB-07), and lets the Storyteller agree with the suggested choices so the game can begin.

const REVEAL_SECONDS := 0.9

@export var phase_label: Label
@export var card: Control
@export var role_label: Label
## Lies over the card, and burns away.
@export var cover: ColorRect
@export var message: Label
@export var agree_button: Button
@export var lobby_button: Button
@export var leave_button: Button
@export var confirm: ConfirmPanel

var _network: Main.NetworkScript


func setup(network: Main.NetworkScript) -> void:
	_network = network
	agree_button.pressed.connect(_on_agree)
	lobby_button.pressed.connect(_on_lobby)
	leave_button.pressed.connect(_on_leave)


func open() -> void:
	role_label.text = ""
	confirm.hide()


func refresh() -> void:
	var view := _network.view
	var is_preparing := view.phase() == Phases.SETUP
	phase_label.text = String(view.phase()).trim_prefix("PHASE_").capitalize()
	if is_preparing:
		phase_label.text = "The Storyteller is preparing"

	var text := _role_text(is_preparing)
	if text != role_label.text:
		role_label.text = text
		if text != "":
			UiTween.play_shader(cover, REVEAL_SECONDS)
	card.visible = text != ""

	var is_waiting := _network.room.is_waiting()
	message.text = ""
	if is_waiting:
		message.text = "The Storyteller lost their connection. Waiting for them to return."
	agree_button.visible = not view.question().is_empty()
	lobby_button.visible = _network.is_host() and (is_waiting or view.winner() != Winners.NONE)
	lobby_button.text = "End the game" if is_waiting else "Back to the lobby"


func show_refusal(text: String) -> void:
	message.text = text
	UiTween.wobble(message)


func _role_text(is_preparing: bool) -> String:
	if _network.my_id == _network.room.storyteller_id:
		return "You are the Storyteller"
	if _network.view.role_id() != &"":
		return "You are the %s" % RoleDef.load_by_id(_network.view.role_id()).display_name
	return "" if is_preparing else "You are watching"


func _on_agree() -> void:
	var number: int = _network.view.question()["number"]
	_network.request(RequestKinds.CONFIRM, {"question": number})


func _on_lobby() -> void:
	var back := _network.request.bind(RequestKinds.BACK_TO_LOBBY)
	if _network.room.is_waiting():
		confirm.ask("End the game without a winner?", "End the game", back)
	else:
		back.call()


func _on_leave() -> void:
	confirm.ask("Leave the game? You can't come back to it.", "Leave", _network.leave_room)
