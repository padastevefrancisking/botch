class_name WebSocketTransport
extends Transport
## A second way to connect, to prove that [Transport] is all Network needs. Like a real service, it
## takes a moment before it's ready. No `test_` prefix, so GUT does not run it.

const ADDRESS := "127.0.0.1"


func host() -> void:
	await get_tree().create_timer(0.05).timeout

	# Unlike ENet, it can't say which port it got, so find a free one first
	var probe := TCPServer.new()
	probe.listen(0, ADDRESS)
	var port := probe.get_local_port()
	probe.stop()

	var peer := WebSocketMultiplayerPeer.new()
	peer.create_server(port, ADDRESS)
	self.code = "WS%d" % port
	opened.emit(peer, true)


func join(p_code: String) -> void:
	await get_tree().create_timer(0.05).timeout
	var peer := WebSocketMultiplayerPeer.new()
	peer.create_client("ws://%s:%s" % [ADDRESS, p_code.trim_prefix("WS")])
	opened.emit(peer, false)
