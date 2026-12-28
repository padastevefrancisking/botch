class_name FakeService
extends RefCounted
## Stands in for the online room service: one room, whose code outlives its host (NET-08). It keeps
## the join order and tells the next in line to host. No `test_` prefix, so GUT does not run it.

const CODE := "ABC234"

## False while the service is down. People already connected don't notice (NET-14).
var is_up := true
## Everyone's transport in join order. The first one hosts.
var order: Array[FakeTransport] = []
var port := 0


class FakeTransport:
	extends Transport

	var service: FakeService

	func host() -> void:
		self.code = CODE
		service.order.append(self)
		open_as_host()

	func join(p_code: String) -> void:
		if not service.is_up:
			failed.emit(RefuseReasons.CONNECTION_FAILED)
		elif p_code != CODE or service.order.is_empty():
			failed.emit(RefuseReasons.ROOM_NOT_FOUND)
		else:
			self.code = CODE
			service.order.append(self)
			open_as_client()

	## The service says who hosts next, so there's nothing to do until it does.
	func lost_host() -> void:
		pass

	func open_as_host() -> void:
		var peer := ENetMultiplayerPeer.new()
		peer.set_bind_ip(LocalTransport.ADDRESS)
		peer.create_server(0, LocalTransport.MAX_CLIENTS)
		service.port = peer.host.get_local_port()
		opened.emit(peer, true)

	func open_as_client() -> void:
		var peer := ENetMultiplayerPeer.new()
		peer.create_client(LocalTransport.ADDRESS, service.port)
		opened.emit(peer, false)

	func _exit_tree() -> void:
		service.lose([self])


func transport() -> Transport:
	var out := FakeTransport.new()
	out.service = self
	return out


## These people are gone. If the host was one of them, the next in line takes over.
func lose(gone: Array) -> void:
	if order.is_empty():
		return

	var old_host := order[0]
	for t: FakeTransport in gone:
		order.erase(t)
	if order.is_empty() or order[0] == old_host:
		return

	order[0].open_as_host()
	for t in order.slice(1):
		t.open_as_client()


## Someone the service had given up on is back, last in line.
func bring_back(t: FakeTransport) -> void:
	order.append(t)
	t.open_as_client()
