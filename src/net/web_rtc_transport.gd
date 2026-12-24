class_name WebRtcTransport
extends Transport

## Connects everyone straight to the host over WebRTC (NET-03), or through a relay where that's not
## possible. A [RoomService] introduces them to each other, and chooses the next host (NET-08).

const HOST_PEER := 1

var service: RoomService

var _peer: WebRTCMultiplayerPeer
var _is_host := false
var _round := 0
var _ice_servers: Array = []
## How long we have been without the host, and since we last asked the service for help.
var _seconds_lost := 0.0
var _seconds_tried := 0.0


func _init(p_service: RoomService = null) -> void:
	self.service = p_service if p_service != null else RoomService.new()
	self.service.welcomed.connect(_on_welcomed)
	self.service.introduced.connect(_on_introduced)
	self.service.refused.connect(_on_refused)


func host() -> void:
	self.service.start(self.identity)


func join(p_code: String) -> void:
	# An empty code would open a new room
	if p_code.strip_edges() == "":
		failed.emit(RefuseReasons.ROOM_NOT_FOUND)
		return
	self.service.start(self.identity, p_code)


## The service tells us when there is a new host. Until then we keep looking for the one we had, as
## maybe only our own connection failed.
func lost_host() -> void:
	_peer = null
	_seconds_lost = 0.0
	_seconds_tried = 0.0


func _process(delta: float) -> void:
	self.service.poll(delta)
	if _is_host or _is_connected():
		return

	_seconds_lost += delta
	_seconds_tried += delta
	if _seconds_lost > NetConfig.GIVE_UP_SECONDS:
		_fail(RefuseReasons.CONNECTION_FAILED)
	elif _seconds_tried > NetConfig.RETRY_SECONDS and _round > 0:
		_seconds_tried = 0.0
		_peer = null
		self.service.reconnect()


func _exit_tree() -> void:
	self.service.leave()


func _is_connected() -> bool:
	return _peer != null and _peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


func _fail(reason: StringName) -> void:
	self.service.stop()
	failed.emit(reason)


func _on_refused(reason: StringName) -> void:
	# The room may have closed while the service was down. Whoever is still connected can play on
	if not (_is_host and _peer != null) and not _is_connected():
		failed.emit(reason)


func _on_welcomed(is_host: bool, round_number: int, connection: int, ice_servers: Array) -> void:
	self.code = self.service.code
	_ice_servers = ice_servers

	# Only our line to the service was gone, so what we have still works
	var is_same := round_number == _round and is_host == _is_host
	if is_same and _peer != null and (is_host or _is_connected()):
		return

	_is_host = is_host
	_round = round_number
	_seconds_lost = 0.0
	_seconds_tried = 0.0
	_peer = WebRTCMultiplayerPeer.new()
	if is_host:
		_peer.create_server()
		opened.emit(_peer, true)
		return

	_peer.create_client(connection)
	var link := _add_link(HOST_PEER)
	if link == null:
		_fail(RefuseReasons.CONNECTION_FAILED)
		return
	opened.emit(_peer, false)
	link.create_offer()


## Prepares the connection to one other game. Returns null if WebRTC doesn't work here.
func _add_link(peer_id: int) -> WebRTCPeerConnection:
	var link := WebRTCPeerConnection.new()
	if link.initialize({"iceServers": _ice_servers}) != OK:
		return null

	link.session_description_created.connect(_on_description.bind(peer_id))
	link.ice_candidate_created.connect(_on_candidate.bind(peer_id))
	return link if _peer.add_peer(link, peer_id) == OK else null


func _link(peer_id: int) -> WebRTCPeerConnection:
	return _peer.get_peer(peer_id)["connection"]


func _on_description(type: String, sdp: String, peer_id: int) -> void:
	_link(peer_id).set_local_description(type, sdp)
	self.service.introduce(peer_id, {"type": type, "sdp": sdp})


func _on_candidate(media: String, index: int, candidate: String, peer_id: int) -> void:
	var data := {"media": media, "index": index, "candidate": candidate}
	self.service.introduce(peer_id, data)


## [param data] was written by another game, so it may hold anything.
func _on_introduced(from: int, data: Dictionary) -> void:
	if _peer == null:
		return

	var peer_id := from if _is_host else HOST_PEER
	var type: Variant = data.get("type")
	if _is_host and type is String and type == "offer" and not _peer.has_peer(peer_id):
		_add_link(peer_id)
	if not _peer.has_peer(peer_id):
		return

	var link := _link(peer_id)
	if type is String and data.get("sdp") is String:
		if type == ("offer" if _is_host else "answer"):
			link.set_remote_description(type, data["sdp"])
	elif data.get("media") is String and data.get("candidate") is String:
		link.add_ice_candidate(data["media"], int(str(data.get("index"))), data["candidate"])
