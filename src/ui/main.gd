class_name Main
extends Control

## The game's window. Shows the main menu, the lobby or the game, whichever fits where we are in
## [code]Network[/code].

const NetworkScript := preload("res://src/autoloads/network.gd")
const WIPE_SECONDS := 0.4
const MUSIC_FADE_SECONDS := 0.8

@export var menu: MainMenu
@export var lobby: LobbyScreen
@export var game: GameScreen
@export var settings_panel: SettingsPanel
@export var credits_panel: CreditsPanel
## Covers everything while we look for the host.
@export var reconnecting: Control
## Stops looking, but keeps our seat (NET-11).
@export var back_button: Button
## Covers the new screen for a moment, then clears.
@export var wipe: ColorRect
## For the menu and the lobby.
@export var music: AudioStreamPlayer
## Played for every button.
@export var click: AudioStreamPlayer

## Tests replace these three before adding the scene.
var network: NetworkScript = Network
## Makes the [Transport] for each new connection.
var new_transport := func() -> Transport: return WebRtcTransport.new()
var settings := Settings.new()

var _screen: Control
var _music_fade: Tween


func _ready() -> void:
	settings.restore()
	settings.apply()
	settings_panel.setup(settings)
	menu.setup(network, new_transport, settings)
	lobby.setup(network)
	game.setup(network, settings_panel)
	back_button.pressed.connect(network.stop_connecting)
	menu.settings_button.pressed.connect(settings_panel.open)
	lobby.settings_button.pressed.connect(settings_panel.open)
	game.menu.settings_button.pressed.connect(settings_panel.open)
	menu.credits_button.pressed.connect(credits_panel.open)
	UiTween.liven_buttons(self)
	_add_clicks()

	network.room_changed.connect(_refresh)
	network.view_changed.connect(_refresh)
	network.refused.connect(_on_refused)
	network.connection_lost.connect(_on_connection_lost)
	network.game_stopped.connect(_on_game_stopped)
	_refresh()


func _add_clicks() -> void:
	for button: Button in find_children("*", "Button", true, false):
		button.pressed.connect(click.play)
	# So people hear how loud it is now
	settings_panel.sounds_slider.value_changed.connect(click.play.unbind(1))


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
	settings_panel.hide()
	credits_panel.hide()
	screen.open()
	_play_music(screen != game)
	if not is_first:
		UiTween.play_shader(wipe, WIPE_SECONDS)


func _play_music(is_wanted: bool) -> void:
	if _music_fade != null:
		_music_fade.kill()
	if is_wanted:
		music.volume_linear = 1.0
		if not music.playing:
			music.play()
	elif music.playing:
		_music_fade = create_tween()
		_music_fade.tween_property(music, "volume_linear", 0.0, MUSIC_FADE_SECONDS)
		_music_fade.tween_callback(music.stop)


func _on_refused(kind: StringName, reason: StringName) -> void:
	# Without a kind, we can't be in the room. We hang up a moment later, because the host's answer
	# came through the connection that closes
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
