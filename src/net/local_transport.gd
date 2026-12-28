class_name LocalTransport
extends Transport

## Connects games running on the same computer, for development and tests. The code is a
## port, and the room closes with its host.

const ADDRESS := "127.0.0.1"
const MAX_CLIENTS := 32


func host() -> void:
	var peer := ENetMultiplayerPeer.new()
	peer.set_bind_ip(ADDRESS)
	# Port 0 lets the system pick a free one, so several rooms can be open at once
	if peer.create_server(0, MAX_CLIENTS) != OK:
		failed.emit(RefuseReasons.CONNECTION_FAILED)
		return

	self.code = str(peer.host.get_local_port())
	opened.emit(peer, true)


func join(p_code: String) -> void:
	var peer := ENetMultiplayerPeer.new()
	var port := p_code.to_int() if p_code.is_valid_int() else 0
	if port < 1 or port > 65535 or peer.create_client(ADDRESS, port) != OK:
		failed.emit(RefuseReasons.ROOM_NOT_FOUND)
		return

	opened.emit(peer, false)
