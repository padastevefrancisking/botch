@abstract class_name Transport
extends Node

## How the computers in a room reach each other, such as over WebRTC or through a server. [code]
## Network[/code] only knows this class, so another method is one more subclass and nothing else.
##
## To add one, override [method host] and [method join]. Both may take their time: emit
## [signal opened] with any [MultiplayerPeer] once it exists, or [signal failed] if it can't work.
## The host must be peer 1. It's a node, so it can use [code]_process[/code], and it's freed when we
## leave the room.

## [param peer] can be used from now on. A client's may still be connecting. Sent again whenever the
## host changes, or we got through to them again. [param is_host] is whether that's us now.
signal opened(peer: MultiplayerPeer, is_host: bool)
## It didn't work, and won't by itself. [param reason] is a [RefuseReasons] id.
signal failed(reason: StringName)
## Nobody can join or return any more, but whoever is connected can play on (NET-14).
signal closed

## Shows a room service that we're the same person after our connection dropped. It has nothing to
## do with the secret the host knows us by, so neither of them can pretend to be us to the other.
## [code]Network[/code] sets it.
var identity := ""
## What others type to join. Set it before the host's [signal opened].
var code := ""

## Opens a new room, with us as its host.
@abstract func host() -> void

## Connects to the host of the room called [param p_code].
@abstract func join(p_code: String) -> void


## Our connection to the host is gone. Override it if the room can outlive that (NET-08), and send
## [signal opened] or [signal failed] once it's clear how it goes on.
func lost_host() -> void:
	failed.emit(RefuseReasons.CONNECTION_FAILED)
