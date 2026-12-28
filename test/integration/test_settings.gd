extends GutTest
## IT-MENU: the settings, changed through their panel, and the credits. Every test uses its own
## file, never the one of whoever runs the tests.

const HOST := OnlineTable.HOST
const FIVE := [Roles.IMP, Roles.POISONER, Roles.MONK, Roles.UNDERTAKER, Roles.SLAYER]
const MAIN := preload("res://scenes/main.tscn")

var _table: OnlineTable
var _service: FakeService
var _path := "user://test_settings_%d.cfg" % OS.get_process_id()


func before_each() -> void:
	_service = FakeService.new()
	_table = add_child_autofree(OnlineTable.new())
	_table.new_transport = _service.transport


func after_each() -> void:
	await _table.close()
	DirAccess.remove_absolute(_path)
	Settings.new(_path).apply()


func test_it_menu_01_menu_02_everything_is_remembered() -> void:
	var window := _open_window()
	assert_almost_eq(_volume(AudioBuses.MUSIC), 0.6, 0.01)
	window.menu.settings_button.pressed.emit()
	var panel := window.settings_panel
	assert_true(panel.visible)
	panel.music_slider.value = 25
	panel.sounds_slider.value = 0
	panel.full_screen_box.button_pressed = true
	panel.animations_box.button_pressed = true
	assert_almost_eq(_volume(AudioBuses.MUSIC), 0.25, 0.01, "without a Save button")
	assert_true(UiTween.is_off)
	window.free()

	# As if the game was closed
	Settings.new("user://none.cfg").apply()
	assert_false(UiTween.is_off)
	window = _open_window()
	assert_almost_eq(_volume(AudioBuses.MUSIC), 0.25, 0.01)
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(AudioBuses.SOUNDS)))
	assert_false(AudioServer.is_bus_mute(AudioServer.get_bus_index(AudioBuses.MUSIC)))
	assert_true(UiTween.is_off)

	window.menu.settings_button.pressed.emit()
	panel = window.settings_panel
	assert_eq([panel.music_slider.value, panel.sounds_slider.value], [25.0, 0.0])
	assert_eq([panel.music_label.text, panel.sounds_label.text], ["25%", "0%"])
	assert_true(panel.full_screen_box.button_pressed)
	assert_true(panel.animations_box.button_pressed)


func test_it_menu_01_menu_02_name_is_remembered() -> void:
	var window := _open_window()
	window.menu.name_edit.text = " Niño "
	window.menu.create_button.pressed.emit()
	window.free()
	assert_eq(_open_window().menu.name_edit.text, "Niño")


func test_it_menu_02_menu_02_impossible_values() -> void:
	const KEYS := ["music_volume", "sounds_volume", "is_full_screen", "player_name"]
	for values: Array in [
		[5.0, -1.0, "yes", 12],
		[NAN, INF, 1, null],
		["loud", [], {}, ["Ana"]],
		[true, null, 0.5, {}]
	]:
		var file := ConfigFile.new()
		for i in KEYS.size():
			file.set_value(Settings.SECTION, KEYS[i], values[i])
		file.set_value(Settings.SECTION, "has_fewer_animations", true)
		file.save(_path)

		var settings := Settings.new(_path)
		settings.restore()
		var usual := Settings.new()
		for key: String in KEYS:
			assert_eq(settings.get(key), usual.get(key), "%s in %s" % [key, values])
		assert_true(settings.has_fewer_animations, "the one that made sense")

	var too_long := Settings.new(_path)
	too_long.player_name = "N".repeat(500)
	too_long.store()
	too_long.restore()
	assert_eq(too_long.player_name.length(), RoomLimits.NAME_LENGTH)


func test_it_menu_02_menu_02_damaged_file() -> void:
	var file := FileAccess.open(_path, FileAccess.WRITE)
	file.store_string('[settings]\nmusic_volume=0.1\nplayer_name="An')
	file.close()
	var window := _open_window()
	assert_true(window.menu.visible)
	assert_eq(window.settings.music_volume, Settings.new().music_volume)
	assert_engine_error("ConfigFile")


func test_it_menu_03_menu_02_fewer_animations() -> void:
	await _table.open(5)
	var settings := Settings.new(_path)
	settings.has_fewer_animations = true
	settings.store()
	var window := _open_window(_table.sides[3])
	window.lobby.settings_button.pressed.emit()
	assert_eq(window.settings_panel.panel.modulate.a, 1.0)
	assert_eq(window.settings_panel.panel.scale, Vector2.ONE)

	await _table.start_game(FIVE)
	assert_true(window.game.visible)
	assert_eq(window.game.card.role_label.text, "You are the Monk")
	assert_false(window.wipe.visible)
	assert_false(window.game.card.cover.visible, "the card is open at once")


func test_it_menu_06_menu_02_closing_the_settings() -> void:
	await _table.open(5)
	var window := _open_window(_table.sides[3])
	var panel := window.settings_panel
	window.lobby.settings_button.pressed.emit()
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	get_viewport().push_input(escape)
	assert_false(panel.visible)

	window.lobby.settings_button.pressed.emit()
	panel.back_button.pressed.emit()
	assert_false(panel.visible)

	# It must not cover the role card
	window.lobby.settings_button.pressed.emit()
	await _table.start_game(FIVE)
	assert_true(window.game.visible)
	assert_false(panel.visible)


func test_it_menu_07_menu_02_music_and_sounds() -> void:
	await _table.open(5)
	var window := _open_window(_table.sides[3])
	assert_true(window.music.playing)
	assert_true((window.music.stream as AudioStreamOggVorbis).loop)
	assert_eq([window.music.bus, window.click.bus], [AudioBuses.MUSIC, AudioBuses.SOUNDS])
	assert_false(window.click.playing)
	window.lobby.copy_button.pressed.emit()
	assert_true(window.click.playing)

	await _table.start_game(FIVE)
	await _table.until(func() -> bool: return not window.music.playing)
	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(1, [2, 3, 4, 5])
	assert_true(window.lobby.visible)
	assert_true(window.music.playing, "back in the lobby")
	assert_eq(window.music.volume_linear, 1.0)


func test_it_menu_08_net_11_returning_keeps_the_name() -> void:
	await _table.open(1)
	await _table.drop(1)
	var settings := Settings.new(_path)
	settings.player_name = "Ana"
	settings.store()
	var window := _open_window(_table.sides[1])
	window.menu.name_edit.text = ""
	window.menu.return_button.pressed.emit()
	window.settings.restore()
	assert_eq(window.settings.player_name, "Ana")


func test_it_menu_11_menu_04_version_is_shown() -> void:
	var window := _open_window()
	var version: String = ProjectSettings.get_setting("application/config/version")
	assert_ne(version, "")
	assert_eq(window.menu.version_label.text, version)


func test_it_menu_09_menu_03_credits() -> void:
	await _table.open(0)
	var window := _open_window()
	var panel := window.credits_panel
	assert_false(panel.visible)
	window.menu.credits_button.pressed.emit()
	assert_true(panel.visible)
	panel.back_button.pressed.emit()
	assert_false(panel.visible)

	window.menu.credits_button.pressed.emit()
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	get_viewport().push_input(escape)
	assert_false(panel.visible)

	# The answer of the host may come while they are open
	window.menu.code_edit.text = FakeService.CODE
	window.menu.name_edit.text = "Ana"
	window.menu.join_button.pressed.emit()
	window.menu.credits_button.pressed.emit()
	await _table.until(func() -> bool: return window.lobby.visible)
	assert_false(panel.visible)


func test_it_menu_10_menu_02_fog() -> void:
	var window := _open_window()
	var fog := window.menu.fog
	var start := fog.time
	fog._process(1.0)
	assert_gt(fog.time, start)

	window.settings_panel.animations_box.button_pressed = true
	start = fog.time
	fog._process(1.0)
	assert_eq(fog.time, start, "it stands still")
	window.settings_panel.animations_box.button_pressed = false
	window.menu.hide()
	fog._process(1.0)
	assert_eq(fog.time, start, "nobody sees it")


## The game's window, on a computer that isn't in a room unless [param network] is.
func _open_window(network: OnlineTable.NetworkScript = null) -> Main:
	var window: Main = MAIN.instantiate()
	window.network = network if network != null else _table._add_side()
	window.new_transport = _service.transport
	window.settings = Settings.new(_path)
	return add_child_autofree(window)


func _volume(bus: StringName) -> float:
	return AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(bus))
