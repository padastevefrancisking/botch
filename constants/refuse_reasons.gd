class_name RefuseReasons
extends RefCounted

## Why the host refused someone. The screens turn these into messages.

## Not refused.
const NONE := &""
## No open room has that code.
const ROOM_NOT_FOUND := &"REFUSED_ROOM_NOT_FOUND"
## The [Transport] couldn't open a room or reach it.
const CONNECTION_FAILED := &"REFUSED_CONNECTION_FAILED"
## The same person connected from a second copy of the game, which takes over (NET-11).
const CONNECTED_ELSEWHERE := &"REFUSED_CONNECTED_ELSEWHERE"
## Our game is older or newer than theirs (NET-10).
const WRONG_VERSION := &"REFUSED_WRONG_VERSION"
const NAME_EMPTY := &"REFUSED_NAME_EMPTY"
const ROOM_FULL := &"REFUSED_ROOM_FULL"
## Someone else has that character (LOB-09).
const LOOK_TAKEN := &"REFUSED_LOOK_TAKEN"
## The host took them out of the room (LOB-10). They may join again.
const REMOVED := &"REFUSED_REMOVED"
## This person may never do that, such as a spectator voting.
const NOT_ALLOWED := &"REFUSED_NOT_ALLOWED"
## The rules don't allow it at the moment. Also the answer to a night pick while asleep, so it
## doesn't give away whether someone else is awake.
const NOT_NOW := &"REFUSED_NOT_NOW"
## The game would be over after undoing it, because of someone who has left since (ST-13).
const SOMEONE_LEFT := &"REFUSED_SOMEONE_LEFT"
## The Storyteller has to confirm something else first (ST-12).
const WAITING := &"REFUSED_WAITING"
## The message makes no sense, such as a player who doesn't exist.
const BAD_REQUEST := &"REFUSED_BAD_REQUEST"
