extends Node

## The room this computer is in. One computer is the host and runs the game in [GameManager]. The
## others only send it requests, so they never touch [GameManager] themselves (NET-04).

## Someone joined, left or changed spots.
signal room_changed
## We learned something new about the game. See [member view].
signal view_changed
## The host refused to let us in, removed us, or refused our request. [param reason] is a
## [RefuseReasons] id. [param kind] is a [RequestKinds] id, or empty if we can't be in the room.
signal refused(kind: StringName, reason: StringName)
## The connection to the host is gone. Either [signal room_changed] follows when we are back, or
## [signal refused] when we can't be.
signal connection_lost
## We're back in the lobby, but didn't see anyone win: the game stopped without a winner, or we were
## away. Sent again if someone who knows more about the end says that it was different.
## [param reason] is a [StopReasons] id.
signal game_stopped(reason: StringName)

const HOST_PEER := 1
const LONGEST_SECRET := 64

## How long a spot in the lobby is held for someone who is away (NET-11).
var seconds_to_return := 60.0
## The room we can return to with [method return_to_room].
var saved := SavedRoom.new()

var room := Room.new()
## What we know about the game.
var view := GameView.new()
## Who we are in [member room]. Empty until the host lets us in.
var my_id: StringName

var _name := ""
## Proves who we are. Our id comes from it, so any host can check it without having met us.
var _secret := ""
## Proves to the room service who we are. Never sent to the host, who could take our place there.
var _service_secret := ""
## The code of the room we're in or trying to get in. Empty until our own new room has one.
var _code := ""
var _transport: Transport
var _is_leaving := false
## How the last game ended, if we know more about it than the host. Otherwise empty. See
## [method _last_game].
var _own_ending := {}
# Only for the host
var _requests: Requests
var _views: ViewSender
## Who was in the room when we became the host, the old host too. Only they can tell us how the last
## game ended.
var _witnesses: Array[StringName] = []
var _is_waiting := false
var _was_paused := false


func _ready() -> void:
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_host_lost)
	multiplayer.server_disconnected.connect(_on_host_lost)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)


## Opens a room with us as the host. Wait for [signal room_changed] or [signal refused]. The code
## to share is then in [member room].
func host_room(transport: Transport, display_name: String) -> void:
	_close_room()
	_start_as(display_name, _new_secret(), _new_secret(), "")

	var reason := room.join(Member.new(_id_from(_secret), display_name, HOST_PEER))
	if reason != RefuseReasons.NONE:
		transport.free()
		_on_transport_failed(reason)
		return

	_use(transport)
	transport.host()


## Asks the host of the room called [param code] to let us in, as someone new. Wait for
## [signal room_changed] or [signal refused].
func join_room(transport: Transport, code: String, display_name: String) -> void:
	_close_room()
	_start_as(display_name, _new_secret(), _new_secret(), code)
	_use(transport)
	transport.join(code)


## Goes back to the room we lost the connection to, as the same person (NET-11). Check
## [method SavedRoom.exists] on [member saved] first.
func return_to_room(transport: Transport) -> void:
	_close_room()
	if not saved.restore():
		# Unreadable, so there's nothing to offer again
		saved.forget()
		transport.free()
		_on_transport_failed(RefuseReasons.ROOM_NOT_FOUND)
		return

	# Without one, we're new to the service, but the host still knows us
	var service_secret := saved.service_secret
	if service_secret == "":
		service_secret = _new_secret()
	_start_as(saved.display_name, saved.secret, service_secret, saved.code)
	_use(transport)
	transport.join(saved.code)


## Leaves on purpose, so nobody waits for us. Mid-game, a player is Departed at once (RULE-40).
func leave_room() -> void:
	saved.forget()
	if is_host() or my_id == &"":
		stop_connecting()
		return

	# The host hangs up once they know. If they don't, we're gone soon anyway
	_is_leaving = true
	_receive_leave.rpc_id(HOST_PEER)
	get_tree().create_timer(1.0).timeout.connect(_finish_leaving)


## Closes the connection, or stops trying to get one. We can still return to the room in
## [member saved].
func stop_connecting() -> void:
	_close_room()
	room_changed.emit()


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


func _finish_leaving() -> void:
	if _is_leaving:
		_close_room()
		room_changed.emit()


## Closes everything at once, without telling anyone.
func _close_room() -> void:
	if _transport != null:
		# Out of the tree at once, so it can't open anything after we left
		remove_child(_transport)
		_transport.queue_free()
		_transport = null

	_close_peer()
	if is_host():
		GameManager.reset()

	room = Room.new()
	my_id = &""
	view = GameView.new()
	_is_leaving = false
	_own_ending = {}
	_witnesses.clear()
	_requests = null
	_views = null


func _close_peer() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


func _start_as(display_name: String, secret: String, service_secret: String, code: String) -> void:
	_name = display_name
	_secret = secret
	_service_secret = service_secret
	_code = code


func _use(transport: Transport) -> void:
	_transport = transport
	transport.identity = _service_secret.sha256_text()
	add_child(transport)
	transport.opened.connect(_on_transport_opened)
	transport.failed.connect(_on_transport_failed)
	transport.closed.connect(_on_transport_closed)


func _new_secret() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()


func _id_from(secret: String) -> StringName:
	return StringName(secret.sha256_text().left(16))


## So that we can return if the connection drops.
func _save_room() -> void:
	var is_same := saved.secret == _secret and saved.service_secret == _service_secret
	if is_same and saved.code == room.code:
		return

	saved.code = room.code
	saved.display_name = _name
	saved.secret = _secret
	saved.service_secret = _service_secret
	saved.store()


## We're the host from now on, of a new room or of the one whose host just left.
func _become_host() -> void:
	my_id = _id_from(_secret)
	_witnesses.assign(room.members.map(func(m: Member) -> StringName: return m.id))
	if room.member_by_id(my_id) == null:
		room.join(Member.new(my_id, _name))

	var was_playing := room.is_playing
	var ending := _last_game()
	room.last_winner = ending["winner"]
	room.undone_wins = ending["undone_wins"]
	_own_ending = {}
	var me := room.member_by_id(my_id)
	room.take_over(me)
	room.bring_back(me, HOST_PEER)
	if room.code == "":
		room.code = _transport.code
	_code = room.code

	GameManager.reset()
	view = GameView.new()
	_requests = Requests.new(room)
	_requests.member_removed.connect(_on_member_removed)
	_views = ViewSender.new(room, _requests.history)
	_is_waiting = false
	_save_room()
	_update_everyone()

	if was_playing and room.last_winner == Winners.NONE:
		game_stopped.emit(StopReasons.HOST_LEFT)
	_hold_spots()


## Host side: we're in the lobby now, and everyone who is away has some time to return.
func _hold_spots() -> void:
	for m in room.members:
		if not m.is_online:
			_hold_spot(m)


func _hold_spot(member: Member) -> void:
	var timer := get_tree().create_timer(seconds_to_return)
	timer.timeout.connect(_stop_holding.bind(room, member, member.peer_id))


## Whoever isn't back by now loses their spot. [param old_room] and [param old_peer] say which
## absence it was about, as they may be back, or away again.
func _stop_holding(old_room: Room, member: Member, old_peer: int) -> void:
	if not is_host() or room != old_room or not room.members.has(member):
		return
	if member.is_online or member.peer_id != old_peer:
		return
	# Players who drop during a game are the Storyteller's to mark as gone (NET-06)
	if room.is_playing and not room.spectators().has(member):
		return

	room.leave(member)
	_update_everyone()


## Someone else is the host. We may have been until now, if our connection was gone for too long.
func _become_client() -> void:
	if is_host():
		GameManager.reset()

	# Nobody until the host lets us in, so nothing is sent before that
	var was_in := my_id != &""
	my_id = &""
	_requests = null
	_views = null
	if was_in:
		view.is_catching_up = true
		connection_lost.emit()


func _handle(sender: Member, kind: Variant, data: Variant) -> StringName:
	var was_playing := room.is_playing
	var old_winner := GameManager.winner
	var reason := _requests.handle(sender, kind, data)
	# What we knew was about a game that is over, its timer too
	if was_playing and not room.is_playing:
		room.last_winner = view.winner()
		view = GameView.new()
		_hold_spots()
	elif room.is_playing and not was_playing:
		room.game_id = randi()
		room.undone_wins = 0
		# We see how this one ends ourselves
		_witnesses.clear()
	elif room.is_playing and old_winner != Winners.NONE and GameManager.winner != old_winner:
		room.undone_wins += 1
	if reason == RefuseReasons.NONE:
		_update_everyone()
	return reason


## Host side: shows everyone the room, and what they may know about the game, as it is now. Every
## change comes from a request or from someone coming or going, so it's only called after those.
func _update_everyone() -> void:
	_pause_while_waiting()
	room_changed.emit()
	for m in room.members:
		if not m.is_online:
			_views.forget(m)
		elif m.peer_id == HOST_PEER:
			_views.news_for(m).map(_take_news)
		else:
			var room_news := _views.room_news_for(m)
			if not room_news.is_empty():
				_receive_room.rpc_id(m.peer_id, m.id, room_news)
			for news in _views.news_for(m):
				_receive_news.rpc_id(m.peer_id, news)


## The timer stands still while the Storyteller is away (NET-13), then goes on as it was.
func _pause_while_waiting() -> void:
	if room.is_waiting() == _is_waiting:
		return

	_is_waiting = room.is_waiting()
	if _is_waiting:
		_was_paused = GameManager.timer.paused
		GameManager.timer.pause(true)
	elif room.is_playing:
		GameManager.timer.pause(_was_paused)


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
func _receive_join(display_name: Variant, secret: Variant, last_game: Variant) -> void:
	var peer_id := multiplayer.get_remote_sender_id()
	if not is_host() or room.member_by_peer(peer_id) != null:
		return
	if not secret is String or secret.is_empty() or secret.length() > LONGEST_SECRET:
		_receive_refusal.rpc_id(peer_id, &"", RefuseReasons.BAD_REQUEST)
		return

	var member := room.member_by_id(_id_from(secret))
	if member == null:
		var wanted: String = display_name if display_name is String else ""
		member = Member.new(_id_from(secret), wanted, peer_id)
		var reason := room.join(member)
		if reason != RefuseReasons.NONE:
			_receive_refusal.rpc_id(peer_id, &"", reason)
			return
	elif member.peer_id == HOST_PEER:
		return
	else:
		_bring_back(member, peer_id)
	_hear_who_won(member, last_game)
	# Also for someone new: a spectator who dropped is forgotten by the room, but has the same id
	_views.forget(member)
	_update_everyone()


## Host side: we may have been away when the last game ended, or when a win was undone.
## [param member] joined, and may know more (PLAY-13). See [method _last_game] for
## [param last_game], which may hold anything.
func _hear_who_won(member: Member, last_game: Variant) -> void:
	if room.is_playing or not _witnesses.has(member.id) or not last_game is Dictionary:
		return
	if not last_game.get("game_id") is int or not last_game.get("undone_wins") is int:
		return
	var winner: Variant = last_game.get("winner")
	if not winner is StringName or not winner in [Winners.NONE, Winners.GOOD, Winners.EVIL]:
		return
	if not _knows_more(last_game, _last_game()):
		return

	var is_news: bool = winner != room.last_winner
	room.last_winner = winner
	room.undone_wins = last_game["undone_wins"]
	if is_news:
		game_stopped.emit(_stop_reason(true, true))


## What we know about the end of the last game, or the one going on, for a new host who may have
## missed it.
func _last_game() -> Dictionary:
	if not _own_ending.is_empty() and not room.is_playing:
		return _own_ending
	var winner := view.winner() if room.is_playing else room.last_winner
	return {"game_id": room.game_id, "undone_wins": room.undone_wins, "winner": winner}


## Whether [param a] is a later state of the same game than [param b], both from
## [method _last_game]. A win can only be followed by undoing it, so whoever knows of the most
## undone wins is right, and then whoever saw a winner.
func _knows_more(a: Dictionary, b: Dictionary) -> bool:
	if a["game_id"] == 0 or a["game_id"] != b["game_id"]:
		return false
	if a["undone_wins"] != b["undone_wins"]:
		return a["undone_wins"] > b["undone_wins"]
	return a["winner"] != Winners.NONE and b["winner"] == Winners.NONE


## [param member] returned (NET-11). Their old connection may not have noticed yet that it's dead.
func _bring_back(member: Member, peer_id: int) -> void:
	var old_peer := member.peer_id
	var was_online := member.is_online
	room.bring_back(member, peer_id)
	if was_online:
		(multiplayer as SceneMultiplayer).disconnect_peer(old_peer)


@rpc("any_peer", "reliable")
func _receive_leave() -> void:
	var peer_id := multiplayer.get_remote_sender_id()
	var member := room.member_by_peer(peer_id)
	if not is_host() or member == null:
		return

	_requests.leave(member)
	_update_everyone()
	(multiplayer as SceneMultiplayer).disconnect_peer(peer_id)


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
func _receive_room(member_id: StringName, room_view: Dictionary) -> void:
	var old_host := room.host_id
	var old_ending := _last_game()
	var was_playing := room.is_playing
	var was_away := my_id == &""
	my_id = member_id
	_own_ending = {}
	room.load_view(room_view)
	_save_room()
	var ending := _last_game()
	if not room.is_playing and _knows_more(old_ending, ending):
		_own_ending = old_ending

	# What we knew was about a game that is over, from a host who is gone, or from before we were away
	var is_new_host := old_host != &"" and old_host != room.host_id
	if is_new_host or (not room.is_playing and (was_playing or was_away)):
		view = GameView.new()
	room_changed.emit()

	if room.is_playing:
		return
	if was_playing and old_ending["winner"] == Winners.NONE:
		# A new host who was away may only know about an earlier game than ours, or an undone win
		var is_same_game: bool = ending["game_id"] == old_ending["game_id"]
		var knows_winner := not is_new_host or (is_same_game and _own_ending.is_empty())
		game_stopped.emit(_stop_reason(is_new_host, knows_winner))
	elif _knows_more(ending, old_ending) and ending["winner"] != old_ending["winner"]:
		# What we saw or were told before has changed
		game_stopped.emit(_stop_reason(is_new_host or not was_playing, true))


func _stop_reason(is_new_host: bool, knows_winner: bool) -> StringName:
	match room.last_winner if knows_winner else Winners.NONE:
		Winners.GOOD:
			return StopReasons.GOOD_WON
		Winners.EVIL:
			return StopReasons.EVIL_WON
	return StopReasons.HOST_LEFT if is_new_host else StopReasons.HOST_ENDED_IT


@rpc("authority", "reliable")
func _receive_news(news: Dictionary) -> void:
	_take_news(news)


@rpc("authority", "reliable")
func _receive_refusal(kind: StringName, reason: StringName) -> void:
	refused.emit(kind, reason)


func _on_transport_opened(peer: MultiplayerPeer, we_are_host: bool) -> void:
	_close_peer()
	# Off, so people can't list or message each other through the host. Must be set before connecting
	(multiplayer as SceneMultiplayer).server_relay = false
	multiplayer.multiplayer_peer = peer

	if we_are_host:
		_become_host()
	else:
		_become_client()


func _on_transport_failed(reason: StringName) -> void:
	# A wrong code says nothing about the room we can return to
	if reason == RefuseReasons.ROOM_NOT_FOUND and saved.is_for(_code):
		saved.forget()
	_close_room()
	refused.emit(&"", reason)


func _on_transport_closed() -> void:
	if is_host():
		room.is_closed = true
		room_changed.emit()


func _on_connected_to_server() -> void:
	_receive_join.rpc_id(HOST_PEER, _name, _secret, _last_game())


func _on_host_lost() -> void:
	if _is_leaving:
		_finish_leaving()
		return

	my_id = &""
	view.is_catching_up = true
	connection_lost.emit()
	_transport.lost_host()


func _on_peer_disconnected(peer_id: int) -> void:
	var member := room.member_by_peer(peer_id)
	if is_host() and member != null:
		room.drop(member)
		if not room.is_playing:
			_hold_spot(member)
		# Others may have dropped at the same moment, so hear about all of them first
		_update_if_host.call_deferred()


## Tells them why. They hang up once they know, and until then nothing they send counts.
func _on_member_removed(member: Member) -> void:
	if member.is_online:
		_receive_refusal.rpc_id(member.peer_id, &"", RefuseReasons.REMOVED)


func _update_if_host() -> void:
	if is_host():
		_update_everyone()
