extends Node

## The room this computer is in. One computer is the host and runs the game in [GameManager]. The
## others only send it requests, so they never touch [GameManager] themselves (NET-04).

## Someone joined, left or changed spots.
signal room_changed
## We learned something new about the game. See [member view].
signal view_changed
## The host refused to let us in, or refused our request. [param reason] is a [RefuseReasons] id.
## [param kind] is a [RequestKinds] id, or empty if it was about joining.
signal refused(kind: StringName, reason: StringName)
## The connection to the host is gone.
signal connection_lost

const HOST_PEER := 1

var room := Room.new()
## What we know about the game.
var view := GameView.new()
## Who we are in [member room]. Empty until the host lets us in.
var my_id: StringName

var _name := ""
# Only for the host
var _requests: Requests
var _views: ViewSender


func _ready() -> void:
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_lost)
	multiplayer.server_disconnected.connect(_on_connection_lost)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)


## Opens a room with us as the host. [param peer] must already be listening. Returns a
## [RefuseReasons] id.
func host_room(peer: MultiplayerPeer, display_name: String) -> StringName:
	leave_room()

	var me := Member.new(_new_id(), display_name, HOST_PEER)
	var reason := room.join(me)
	if reason != RefuseReasons.NONE:
		return reason

	my_id = me.id
	_requests = Requests.new(room)
	_views = ViewSender.new(room)
	_connect(peer)
	room_changed.emit()
	return RefuseReasons.NONE


## Asks the host behind [param peer] to let us in. Wait for [signal room_changed] or
## [signal refused].
func join_room(peer: MultiplayerPeer, display_name: String) -> void:
	leave_room()
	_name = display_name
	_connect(peer)


## Closes our connection. Does nothing if we aren't in a room.
func leave_room() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_forget_room()


func is_host() -> bool:
	return my_id != &"" and room.host_id == my_id


## Asks the host to do something. [param kind] is a [RequestKinds] id, and [Requests] says what
## [param data] it needs. The host's own requests take the same path as everyone's.
func request(kind: StringName, data := {}) -> void:
	if is_host():
		var reason := _handle(room.member_by_id(my_id), kind, data)
		if reason != RefuseReasons.NONE:
			refused.emit(kind, reason)
	elif my_id != &"":
		_receive_request.rpc_id(HOST_PEER, kind, data)


func _connect(peer: MultiplayerPeer) -> void:
	# Off, so people can't list or message each other through the host. Must be set before connecting
	(multiplayer as SceneMultiplayer).server_relay = false
	multiplayer.multiplayer_peer = peer


func _forget_room() -> void:
	room = Room.new()
	my_id = &""
	view = GameView.new()
	_requests = null
	_views = null


func _new_id() -> StringName:
	return StringName(Crypto.new().generate_random_bytes(8).hex_encode())


func _handle(sender: Member, kind: Variant, data: Variant) -> StringName:
	var reason := _requests.handle(sender, kind, data)
	if reason == RefuseReasons.NONE:
		_update_everyone()
	return reason


## Host side: shows everyone the room, and what they may know about the game, as it is now. Every
## change comes from a request or from someone coming or going, so it's only called after those.
func _update_everyone() -> void:
	room_changed.emit()
	for m in room.members:
		if not m.is_online:
			_views.forget(m)
		elif m.peer_id == HOST_PEER:
			_views.news_for(m).map(_take_news)
		else:
			_receive_room.rpc_id(m.peer_id, m.id, room.to_view())
			for news in _views.news_for(m):
				_receive_news.rpc_id(m.peer_id, news)


func _take_news(news: Dictionary) -> void:
	var known := view.log_entries.size()
	view.apply(news)
	view_changed.emit()

	# At the end, everyone's info is shown at once, which isn't news about us
	if view.winner() != Winners.NONE:
		return
	for entry in view.log_entries.slice(known):
		if entry.kind == LogKinds.TOLD and entry.data["info"]["receiver"] == my_id:
			EventBus.info_received.emit(entry.data["info"])


# From the others to the host. The types are Variant, because anyone could send anything

@rpc("any_peer", "reliable")
func _receive_join(display_name: Variant) -> void:
	var peer_id := multiplayer.get_remote_sender_id()
	if not is_host() or room.member_by_peer(peer_id) != null:
		return

	var wanted: String = display_name if display_name is String else ""
	var reason := room.join(Member.new(_new_id(), wanted, peer_id))
	if reason != RefuseReasons.NONE:
		_receive_refusal.rpc_id(peer_id, &"", reason)
		return
	_update_everyone()


@rpc("any_peer", "reliable")
func _receive_request(kind: Variant, data: Variant) -> void:
	# The connection says who sent it. Whatever the data says about that is ignored
	var peer_id := multiplayer.get_remote_sender_id()
	var sender := room.member_by_peer(peer_id)
	if not is_host() or sender == null:
		return

	var reason := _handle(sender, kind, data)
	if reason != RefuseReasons.NONE:
		var known := kind is StringName or kind is String
		_receive_refusal.rpc_id(peer_id, StringName(kind) if known else &"", reason)


# From the host to the others

@rpc("authority", "reliable")
func _receive_room(member_id: StringName, view: Dictionary) -> void:
	my_id = member_id
	room.load_view(view)
	room_changed.emit()


@rpc("authority", "reliable")
func _receive_news(news: Dictionary) -> void:
	_take_news(news)


@rpc("authority", "reliable")
func _receive_refusal(kind: StringName, reason: StringName) -> void:
	refused.emit(kind, reason)


func _on_connected_to_server() -> void:
	_receive_join.rpc_id(HOST_PEER, _name)


func _on_connection_lost() -> void:
	leave_room()
	connection_lost.emit()


func _on_peer_disconnected(peer_id: int) -> void:
	var member := room.member_by_peer(peer_id)
	if is_host() and member != null:
		room.drop(member)
		_update_everyone()
