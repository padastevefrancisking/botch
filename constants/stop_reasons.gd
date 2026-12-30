class_name StopReasons
extends RefCounted

## Why we are back in the lobby, for whoever didn't see it happen. Sent with
## [code]Network.game_stopped[/code].

## The host left, and the game went with them (NET-08).
const HOST_LEFT := &"STOPPED_HOST_LEFT"
## The host ended it while the Storyteller was away (NET-13).
const HOST_ENDED_IT := &"STOPPED_HOST_ENDED_IT"
## Someone won while we were away (PLAY-13).
const GOOD_WON := &"STOPPED_GOOD_WON"
const EVIL_WON := &"STOPPED_EVIL_WON"
