class_name SavedRoom
extends RefCounted

## The room we were last in, kept on disk so we can return as ourselves even after a restart
## (NET-11). [member secret] proves who we are, so nobody else may see it but the host. Not even the
## host may see [member service_secret], or they could pass for us at the room service.

const SECTION := "room"

var path: String
var code := ""
var display_name := ""
var secret := ""
## Empty in a file from an older version of the game.
var service_secret := ""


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
	self.service_secret = str(file.get_value(SECTION, "service_secret", ""))
	return true


## Whether it's the room called [param p_code]. Reads it again, because every copy of the game on
## this computer shares the file.
func is_for(p_code: String) -> bool:
	return restore() and self.code == p_code


func store() -> void:
	var file := ConfigFile.new()
	file.set_value(SECTION, "code", self.code)
	file.set_value(SECTION, "display_name", self.display_name)
	file.set_value(SECTION, "secret", self.secret)
	file.set_value(SECTION, "service_secret", self.service_secret)
	file.save(self.path)


func forget() -> void:
	if exists():
		DirAccess.remove_absolute(self.path)
