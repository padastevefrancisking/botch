class_name AlignmentReveal
extends Reveal

## Good or evil.

var is_evil: bool


func _init(p_is_evil: bool) -> void:
	self.is_evil = p_is_evil


func kind() -> StringName:
	return RevealKinds.ALIGNMENT


func id() -> StringName:
	return &"EVIL" if self.is_evil else &"GOOD"


func alternatives() -> Array[Reveal]:
	return [AlignmentReveal.new(not self.is_evil)]


func fits(seen: ApparentRoleQuery) -> bool:
	return self.is_evil == seen.is_evil
