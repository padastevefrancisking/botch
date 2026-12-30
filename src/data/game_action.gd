class_name GameAction
extends RefCounted

## One thing that was done in the game, kept by [History]. Holds ids and not the players themselves,
## because playing the game again replaces those.

## The game starts: the Storyteller's choices before the first night.
const START := &"ACTION_START"
## What [method History.next_undo] calls the start when undoing it takes back every choice, and not
## only the last one. Never the kind of an action.
const WHOLE_START := &"ACTION_WHOLE_START"
## Someone left for good. Not something they can ask for, so it isn't in [RequestKinds].
const DEPART := &"ACTION_DEPART"
## The note that a step was taken back.
const NOTE_UNDONE := &"ACTION_NOTE_UNDONE"

## The Storyteller can't undo these, and they stay when an earlier step is undone. Players can take
## their hand back themselves, whoever left is really gone, and everyone has heard an announcement.
const NOT_STEPS: Array[StringName] = [
	RequestKinds.RAISE_HAND, RequestKinds.LOWER_HAND, RequestKinds.ANNOUNCE, DEPART, NOTE_UNDONE
]

## A [RequestKinds] id, or one of those above.
var kind: StringName
## Whose action it is. Empty for the Storyteller's own.
var player_id: StringName
## Whether the Storyteller did it for that player (ST-16).
var is_by_storyteller: bool
var data: Dictionary
## What the Storyteller answered, in order. Null where they agreed with the default.
var answers := []

## The timer just before, from [method PhaseTimer.to_view].
var timer_before: Dictionary
## What it wrote in the log, from [method LogEntry.to_view].
var entries: Array[Dictionary] = []
## Whether a night or a day began with it.
var starts_half_day := false


func _init(
	p_kind: StringName, p_player_id: StringName, p_data := {}, p_is_by_storyteller := false
) -> void:
	self.kind = p_kind
	self.player_id = p_player_id
	# A copy, so it's still the same when the game is played again
	self.data = p_data.duplicate(true)
	self.is_by_storyteller = p_is_by_storyteller


## Whether a player did it themselves, so the Storyteller has to confirm it (ST-12).
func is_by_player() -> bool:
	return is_step() and self.player_id != &"" and not self.is_by_storyteller


## What a screen needs to describe it: "kind", "player", and "targets", a list of ids. The
## Storyteller's own steps have no targets, and nobody has checked what else is in their data.
func to_view() -> Dictionary:
	var ids := []
	if self.player_id != &"":
		ids = self.data.get("targets", [self.data["target"]] if "target" in self.data else [])
	return {
		"kind": self.kind,
		"player": self.player_id,
		"targets": ids.map(func(id: Variant) -> StringName: return StringName(id)),
	}


## Whether the Storyteller can undo it.
func is_step() -> bool:
	return self.kind not in NOT_STEPS
