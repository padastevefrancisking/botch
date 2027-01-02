class_name RoomService
extends RefCounted

## Our line to the room service (server/room-service). It keeps the code and the join order, says
## who hosts, and passes on what two games need to connect directly. The game itself never goes
## through it, so when it's down only joining and returning stop working (NET-14).

## We're in the room. Sent again for every new host, and after our line to the service was gone.
## [param round_number] goes up with every new host. [param connection] is our number for others.
signal welcomed(is_host: bool, round_number: int, connection: int, ice_servers: Array)
## The game with the number [param from] sent this, to connect to us.
signal introduced(from: int, data: Dictionary)
## The service won't let us in, or can't be reached at all. [param reason] is a [RefuseReasons] id.
signal refused(reason: StringName)

## Close codes. The reason comes with the first one.
const REFUSED := 4000
const REPLACED := 4001
const REASONS: Array[StringName] = [
	RefuseReasons.ROOM_NOT_FOUND,
	RefuseReasons.ROOM_FULL,
	RefuseReasons.WRONG_VERSION,
	RefuseReasons.BAD_REQUEST,
]

var url: String
var version := NetConfig.VERSION
var seconds_to_connect := NetConfig.CONNECT_SECONDS
var code := ""

var _identity := ""
var _round := 0
var _socket: WebSocketPeer
var _said_hello := false
var _connecting_for := 0.0
var _next_ping := 0.0
var _next_try := 0.0


func _init(p_url := NetConfig.SERVICE_URL) -> void:
	self.url = p_url


## Opens a new room, or joins the one called [param p_code].
func start(identity: String, p_code := "") -> void:
	_identity = identity
	self.code = p_code
	_connect()


## Call this every frame.
func poll(delta: float) -> void:
	if _socket == null:
		_next_try -= delta
		if _identity != "" and _next_try <= 0.0:
			_connect()
		return

	_socket.poll()
	match _socket.get_ready_state():
		WebSocketPeer.STATE_CONNECTING:
			# Some systems take very long to notice that nobody answers
			_connecting_for += delta
			if _connecting_for > self.seconds_to_connect:
				_on_closed()
		WebSocketPeer.STATE_OPEN:
			_say_hello_or_ping(delta)
			_read()
		WebSocketPeer.STATE_CLOSED:
			_read()
			_on_closed()


## Passes [param data] on to the game with the number [param to]. Only the host may choose who.
func introduce(to: int, data: Dictionary) -> void:
	_send({"type": "intro", "to": to, "round": _round, "data": data})


## Drops our line and gets a new one, as we can't get through to the host.
func reconnect() -> void:
	if _socket != null:
		_socket.close()
	_connect()


## Leaves the room on purpose, so nobody waits for us.
func leave() -> void:
	_send({"type": "leave"})
	stop()


## Hangs up and doesn't try again.
func stop() -> void:
	_identity = ""
	if _socket != null:
		_socket.close()
		# Sends what is still waiting, as nobody polls it after this
		_socket.poll()
		_socket = null


func _connect() -> void:
	_socket = WebSocketPeer.new()
	_said_hello = false
	_connecting_for = 0.0
	var path := "/host" if self.code == "" else "/join/" + self.code.uri_encode()
	if _socket.connect_to_url(self.url + path) != OK:
		_on_closed()


func _on_closed() -> void:
	var close_code := _socket.get_close_code()
	var reason := StringName(_socket.get_close_reason())
	_socket = null
	_next_try = NetConfig.RETRY_SECONDS

	if close_code == REFUSED and reason in REASONS:
		_refuse(reason)
	elif close_code == REPLACED:
		_refuse(RefuseReasons.CONNECTED_ELSEWHERE)
	elif close_code == REFUSED or _round == 0:
		# Without a round we never got in, so there's nothing to return to
		_refuse(RefuseReasons.CONNECTION_FAILED)


func _refuse(reason: StringName) -> void:
	stop()
	refused.emit(reason)


func _say_hello_or_ping(delta: float) -> void:
	_next_ping -= delta
	if not _said_hello:
		_said_hello = true
		_next_ping = 0.0
		var hello := {"type": "hello", "identity": _identity, "version": self.version}
		_send(hello.merged({"round": _round}))

	if _next_ping <= 0.0:
		_next_ping = NetConfig.PING_SECONDS
		_socket.send_text("ping")


func _send(message: Dictionary) -> void:
	if _socket != null and _socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_socket.send_text(JSON.stringify(message))


func _read() -> void:
	# Any message may make us hang up
	while _socket != null and _socket.get_available_packet_count() > 0:
		var text := _socket.get_packet().get_string_from_utf8()
		if text == "pong":
			continue

		var message: Variant = JSON.parse_string(text)
		if message is Dictionary:
			_handle(message)


func _handle(message: Dictionary) -> void:
	match message.get("type"):
		"welcome":
			self.code = message["code"]
			_round = int(message["round"])
			welcomed.emit(message["is_host"], _round, int(message["you"]), message["ice"])
		"intro":
			# One that was on its way while the host changed is no use any more
			if int(message["round"]) == _round and message["data"] is Dictionary:
				introduced.emit(int(message["from"]), message["data"])
