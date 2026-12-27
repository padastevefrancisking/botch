class_name Main
extends Control

## The game's window. Shows the main menu, the lobby or the game, whichever fits where we are in
## [code]Network[/code].

const NetworkScript := preload("res://src/autoloads/network.gd")
const WIPE_SECONDS := 0.4

@export var menu: MainMenu
@export var lobby: LobbyScreen
@export var game: GameScreen
## Covers everything while we look for the host.
@export var reconnecting: Control
@export var give_up_button: Button
## Covers the new screen for a moment, then clears.
@export var wipe: ColorRect

## Tests replace these two before adding the scene.
var network: NetworkScript = Network
## Makes the [Transport] for each new connection.
var new_transport := func() -> Transport: return WebRtcTransport.new()

var _screen: Control


func _ready() -> void:
	menu.setup(network, new_transport)
	lobby.setup(network)
	game.setup(network)
	give_up_button.pressed.connect(network.leave_room)
	UiTween.liven_buttons(self)

	network.room_changed.connect(_refresh)
	network.view_changed.connect(_refresh)
	network.refused.connect(_on_refused)
	network.connection_lost.connect(_on_connection_lost)
	network.game_stopped.connect(_on_game_stopped)
	_refresh()


func _refresh() -> void:
	reconnecting.hide()
	if network.my_id == &"":
		_show_screen(menu)
		menu.refresh()
	elif network.room.is_playing:
		_show_screen(game)
		game.refresh()
	else:
		_show_screen(lobby)
		lobby.refresh()


func _show_screen(screen: Control) -> void:
	if screen == _screen:
		return

	var is_first := _screen == null
	_screen = screen
	for other: Control in [menu, lobby, game]:
		other.visible = other == screen
	screen.open()
	if not is_first:
		UiTween.play_shader(wipe, WIPE_SECONDS)


func _on_refused(kind: StringName, reason: StringName) -> void:
	# Without a kind it was about joining. We hang up a moment later, because the host's answer came
	# through the connection that closes
	if kind == &"":
		_back_to_menu.call_deferred(reason)
	elif _screen != menu:
		_screen.show_refusal(Messages.REFUSED[reason])


func _back_to_menu(reason: StringName) -> void:
	network.stop_connecting()
	menu.show_refusal(Messages.REFUSED[reason])


func _on_connection_lost() -> void:
	reconnecting.show()
	UiTween.appear(reconnecting)


func _on_game_stopped(reason: StringName) -> void:
	lobby.show_message(Messages.STOPPED[reason])
