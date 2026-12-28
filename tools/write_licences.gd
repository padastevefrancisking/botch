extends SceneTree
## Puts the licences that have to come with the game into a folder. Used by build.ps1:
## [code]godot --headless -s tools/write_licences.gd -- <folder>[/code]

const COPIES := {
	"res://assets/Fonts/LICENSE.txt": "Fonts (Jacquard 12 and 24).txt",
}
const PLUGIN := "res://addons/webrtc_native/"


func _init() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	_write(folder.path_join("Godot Engine.txt"), _godot())

	var copies := COPIES.duplicate()
	for file in DirAccess.get_files_at(PLUGIN):
		if file.begins_with("LICENSE."):
			copies[PLUGIN + file] = "WebRTC plugin (%s).txt" % file.get_extension()
	for source: String in copies:
		_write(folder.path_join(copies[source]), FileAccess.get_file_as_string(source))
	quit()


## Godot's own licence, then those of everything it's built from.
func _godot() -> String:
	var lines := PackedStringArray([Engine.get_license_text()])
	for component in Engine.get_copyright_info():
		lines.append("\n" + component["name"])
		for part: Dictionary in component["parts"]:
			for owner: String in part["copyright"]:
				lines.append("  Copyright " + owner)
			lines.append("  Licence: " + part["license"])
	var licences := Engine.get_license_info()
	for licence: String in licences:
		lines.append("\n\n--- %s ---\n\n%s" % [licence, licences[licence]])
	return "\n".join(lines)


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if text == "" or file == null:
		push_error("Couldn't write " + path)
		quit(1)
		return
	file.store_string(text)
