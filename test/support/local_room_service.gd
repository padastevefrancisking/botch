class_name LocalRoomService
extends RefCounted
## Runs the real room service on this computer, using Node. Set BOTCH_ROOM_SERVICE to an address to
## test another one instead, such as Cloudflare's own `wrangler dev`. No `test_` prefix, so GUT does
## not run it.

const SCRIPT := "res://server/room-service/test/local_server.js"

var url := OS.get_environment("BOTCH_ROOM_SERVICE")
var _process := {}


## Returns whether it's running. It can't without Node.
func start() -> bool:
	if self.url != "":
		return true

	_process = OS.execute_with_pipe("node", [ProjectSettings.globalize_path(SCRIPT), "0"])
	if _process.is_empty():
		return false

	# It prints its port once it's ready
	var port: String = _process["stdio"].get_line()
	self.url = "ws://127.0.0.1:" + port
	return port.is_valid_int()


func can_stop() -> bool:
	return not _process.is_empty()


func stop() -> void:
	if can_stop():
		OS.kill(_process["pid"])
		_process = {}


func transport() -> Transport:
	return WebRtcTransport.new(RoomService.new(self.url))
