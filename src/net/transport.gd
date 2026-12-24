@abstract class_name Transport
extends Node

## How the computers in a room reach each other, such as over WebRTC or through a server. [code]
## Network[/code] only knows this class, so another method is one more subclass and nothing else.
##
## To add one, override [method host] and [method join]. Both may take their time: emit
## [signal opened] with any [MultiplayerPeer] once it exists, or [signal failed] if it can't work.
## The host must be peer 1. It's a node, so it can use [code]_process[/code], and it's freed when we
## leave the room.

## [param peer] can be used from now on. A client's may still be connecting.
signal opened(peer: MultiplayerPeer)
## It didn't work. [param reason] is a [RefuseReasons] id.
signal failed(reason: StringName)

## What others type to join. Set it before the host's [signal opened].
var code := ""

## Opens a new room, with us as its host.
@abstract func host() -> void

## Connects to the host of the room called [param p_code].
@abstract func join(p_code: String) -> void
