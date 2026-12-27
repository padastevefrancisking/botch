class_name Settings
extends RefCounted

## What someone chose for themselves on this computer, kept on disk (MENU-02). Has nothing to do
## with the room or the game.

const SECTION := "settings"

var path: String
## From 0 to 1, like [member sounds_volume].
var music_volume := 0.6
var sounds_volume := 0.8
var is_full_screen := false
var has_fewer_animations := false
var player_name := ""


func _init(p_path := "user://settings.cfg") -> void:
	self.path = p_path


## Reads them back from disk. Whatever is missing or makes no sense stays as it was.
func restore() -> void:
	var file := ConfigFile.new()
	if not FileAccess.file_exists(self.path) or file.load(self.path) != OK:
		return

	self.music_volume = _read_volume(file, "music_volume", self.music_volume)
	self.sounds_volume = _read_volume(file, "sounds_volume", self.sounds_volume)
	self.is_full_screen = _read(file, "is_full_screen", self.is_full_screen)
	self.has_fewer_animations = _read(file, "has_fewer_animations", self.has_fewer_animations)
	self.player_name = _read(file, "player_name", self.player_name)
	self.player_name = self.player_name.left(RoomLimits.NAME_LENGTH)
	# Browsers only allow full screen right after a click
	if OS.has_feature("web"):
		self.is_full_screen = false


func store() -> void:
	var file := ConfigFile.new()
	file.set_value(SECTION, "music_volume", self.music_volume)
	file.set_value(SECTION, "sounds_volume", self.sounds_volume)
	file.set_value(SECTION, "is_full_screen", self.is_full_screen)
	file.set_value(SECTION, "has_fewer_animations", self.has_fewer_animations)
	file.set_value(SECTION, "player_name", self.player_name)
	file.save(self.path)


## Makes the game follow them.
func apply() -> void:
	_set_volume(AudioBuses.MUSIC, self.music_volume)
	_set_volume(AudioBuses.SOUNDS, self.sounds_volume)
	UiTween.is_off = self.has_fewer_animations

	# Only when it changes, or a maximized window would shrink
	var mode := DisplayServer.window_get_mode()
	if self.is_full_screen != (mode == DisplayServer.WINDOW_MODE_FULLSCREEN):
		DisplayServer.window_set_mode(
			(
				DisplayServer.WINDOW_MODE_FULLSCREEN
				if self.is_full_screen
				else DisplayServer.WINDOW_MODE_WINDOWED
			)
		)


func _read(file: ConfigFile, key: String, usual: Variant) -> Variant:
	var value: Variant = file.get_value(SECTION, key, usual)
	return value if typeof(value) == typeof(usual) else usual


func _read_volume(file: ConfigFile, key: String, usual: float) -> float:
	var value: float = _read(file, key, usual)
	return value if value >= 0.0 and value <= 1.0 else usual


func _set_volume(bus: StringName, volume: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_linear(index, volume)
	AudioServer.set_bus_mute(index, volume == 0.0)
