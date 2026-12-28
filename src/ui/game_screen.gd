class_name GameScreen
extends Control

## The game, as a player, a spectator or the Storyteller sees it. Decides what is shown. The parts
## that show it are scenes of their own.
## The Storyteller can't do much yet: only agree with the suggested choices, so the game can begin.

@export var phase_bar: PhaseBar
## The players, for the Storyteller.
@export var circle: PlayerCircle
## The players, for everyone else.
@export var list: PlayerList
@export var list_panel: Control
## What we are, if we have no role.
@export var status_label: Label
@export var message: Label
@export var agree_button: Button
@export var lobby_button: Button
## Turns the role card around.
@export var role_button: Button
@export var leave_button: Button
@export var card: RoleCard
@export var confirm: ConfirmPanel

## The one of the two that we see.
var table: PlayerTable

var _network: Main.NetworkScript
## The role on the card, or empty before we have one.
var _role_id: StringName


func setup(network: Main.NetworkScript) -> void:
	_network = network
	agree_button.pressed.connect(_on_agree)
	lobby_button.pressed.connect(_on_lobby)
	role_button.pressed.connect(_on_role)
	leave_button.pressed.connect(_on_leave)


func open() -> void:
	_role_id = &""
	card.hide()
	confirm.hide()


func refresh() -> void:
	var view := _network.view
	phase_bar.update(view)
	show_table(_is_storyteller())
	table.update(view, _network.room, _network.my_id)
	_refresh_role(view.role_id())
	status_label.text = _status()

	var is_waiting := _network.room.is_waiting()
	message.text = ""
	if is_waiting:
		message.text = "The Storyteller lost their connection. Waiting for them to return."
	agree_button.visible = not view.question().is_empty()
	lobby_button.visible = _network.is_host() and (is_waiting or view.winner() != Winners.NONE)
	lobby_button.text = "End the game" if is_waiting else "Back to the lobby"


## The circle for the Storyteller, or the list, which leaves room for the rest.
func show_table(is_storyteller: bool) -> void:
	table = circle if is_storyteller else list
	circle.visible = is_storyteller
	list_panel.visible = not is_storyteller


func show_refusal(text: String) -> void:
	message.text = text
	UiTween.wobble(message)


## Opens the card by itself only when there is something new on it: at the start, and for a new Imp.
func _refresh_role(role_id: StringName) -> void:
	role_button.visible = role_id != &""
	if role_id == &"":
		card.hide()
	elif role_id != _role_id:
		_role_id = role_id
		card.open(RoleDef.load_by_id(role_id))


func _is_storyteller() -> bool:
	return _network.my_id == _network.room.storyteller_id


func _status() -> String:
	if _is_storyteller():
		return "You are the Storyteller."
	if _network.view.player(_network.my_id).is_empty() and _network.view.phase() != Phases.SETUP:
		return "You are watching."
	return ""


func _on_agree() -> void:
	var number: int = _network.view.question()["number"]
	_network.request(RequestKinds.CONFIRM, {"question": number})


func _on_role() -> void:
	if card.visible:
		card.hide()
	else:
		card.open(RoleDef.load_by_id(_role_id))


func _on_lobby() -> void:
	var back := _network.request.bind(RequestKinds.BACK_TO_LOBBY)
	if _network.room.is_waiting():
		confirm.ask("End the game without a winner?", "End the game", back)
	else:
		back.call()


func _on_leave() -> void:
	confirm.ask("Leave the game? You can't come back to it.", "Leave", _network.leave_room)
