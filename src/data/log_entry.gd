class_name LogEntry
extends RefCounted

## One line of the [GameLog].

## A [LogKinds] id, which says what [member data] holds.
var kind: StringName
## Ids and numbers only, so it can be sent to the players.
var data: Dictionary
## Whether players may see it during the game.
var is_public: bool


func _init(p_kind: StringName, p_data: Dictionary, p_is_public: bool) -> void:
	self.kind = p_kind
	self.data = p_data
	self.is_public = p_is_public


func equals(other: LogEntry) -> bool:
	return kind == other.kind and data == other.data and is_public == other.is_public


func to_view() -> Dictionary:
	return {"kind": self.kind, "data": self.data, "is_public": self.is_public}


static func from_view(view: Dictionary) -> LogEntry:
	return LogEntry.new(view["kind"], view["data"], view["is_public"])
