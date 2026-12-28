class_name StopReasons
extends RefCounted

## Why a game stopped without a winner. Sent with [code]Network.game_stopped[/code].

## The host left, and the game went with them (NET-08).
const HOST_LEFT := &"STOPPED_HOST_LEFT"
## The host ended it while the Storyteller was away (NET-13).
const HOST_ENDED_IT := &"STOPPED_HOST_ENDED_IT"
