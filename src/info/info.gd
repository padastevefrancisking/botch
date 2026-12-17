@abstract class_name Info
extends RefCounted

var reveal: Reveal
var receiver: PlayerState

@abstract func kind() -> StringName

## The same info with each other possible answer. The Storyteller picks from these
## when the receiver is hexed.
@abstract func false_versions() -> Array[Info]

## Ids and numbers only
@abstract func to_view() -> Dictionary
