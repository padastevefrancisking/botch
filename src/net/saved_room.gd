class_name SavedRoom
extends RefCounted

## The room we were last in, kept on disk so we can return as ourselves even after a restart
## (NET-11). [member secret] proves who we are, so nobody else may see it but the host.

const SECTION := "room"

var path: String
var code := ""
var display_name := ""
var secret := ""


func _init(p_path := "user://last_room.cfg") -> void:
	self.path = p_path


func exists() -> bool:
	return FileAccess.file_exists(self.path)


## Reads it back from disk. Returns whether there was one.
func restore() -> bool:
	var file := ConfigFile.new()
	if file.load(self.path) != OK:
		return false

	self.code = str(file.get_value(SECTION, "code", ""))
	self.display_name = str(file.get_value(SECTION, "display_name", ""))
	self.secret = str(file.get_value(SECTION, "secret", ""))
	return true


func store() -> void:
	var file := ConfigFile.new()
	file.set_value(SECTION, "code", self.code)
	file.set_value(SECTION, "display_name", self.display_name)
	file.set_value(SECTION, "secret", self.secret)
	file.save(self.path)


func forget() -> void:
	if exists():
		DirAccess.remove_absolute(self.path)
