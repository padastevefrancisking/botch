# gdlint:disable=max-public-methods
class_name OnlineTable
extends Node
## A host and its clients in one process, connected over localhost. Each side has its own Network,
## at the same path under its own MultiplayerAPI. Only the host's side uses GameManager, as in a
## real game. No `test_` prefix, so GUT does not run it.


## Sits next to each Network, so its messages arrive in order with theirs.
class Echo:
	extends Node

	var pings := []
	var last := 0

	func is_client() -> bool:
		var peer := multiplayer.multiplayer_peer
		var is_open := peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED
		return is_open and not multiplayer.is_server()

	@rpc("any_peer", "reliable")
	func ping(number: int) -> void:
		pings.append(number)

	@rpc("authority", "reliable")
	func pong(number: int) -> void:
		last = number


const NetworkScript := preload("res://src/autoloads/network.gd")
const HOST := 0
const TIMEOUT_MS := 5000

## The Network of each side. The host is first, then the clients in join order.
var sides: Array[NetworkScript] = []
## Every refusal so far, as [side, kind, reason].
var refusals := []

## Everything each side was sent about the game, by side: one [method GameView] state and log per
## message.
var seen: Array[Array] = []

## Makes the [Transport] each side uses.
var new_transport := func() -> Transport: return LocalTransport.new()

## What each new side runs. A test can use a subclass, to see what arrives.
var network_script: GDScript = NetworkScript

var _echoes: Array[Echo] = []
var _round := 0


## The side that is the host now. Side 0, until it leaves.
func host() -> int:
	for side in sides.size():
		if sides[side].is_host():
			return side
	return HOST


## The side that is the Storyteller now.
func storyteller() -> int:
	for side in sides.size():
		if id(side) != &"" and id(side) == host_room().storyteller_id:
			return side
	return HOST


## Opens a room hosted by "P0", then lets "P1", "P2"... join one at a time.
func open(clients: int) -> void:
	_add_side().host_room(new_transport.call(), "P0")
	await until(func() -> bool: return host_room().code != "")

	for i in clients:
		await join("P%d" % (i + 1))


## Connects one more client and waits for the host's answer. Returns its side.
func join(display_name: String) -> int:
	var side := sides.size()
	var network := _add_side()
	var before := refusals.size()
	network.join_room(new_transport.call(), host_room().code, display_name)
	await until(func() -> bool: return network.my_id != &"" or refusals.size() > before)
	await settle()
	return side


## Cuts the connection of [param side], as when their internet fails, and waits until the host
## noticed.
func drop(side: int) -> void:
	var member := host_room().member_by_id(id(side))
	sides[side]._close_room()
	var is_gone := func() -> bool:
		return not member.is_online or not host_room().members.has(member)
	await until(is_gone)
	await settle()


## The computers of [param gone] are switched off at the same moment.
func switch_off(service: FakeService, gone: Array) -> void:
	service.lose(gone.map(func(side: int) -> Transport: return sides[side]._transport))
	for side: int in gone:
		sides[side]._close_room()


## [param side] goes back to the room they dropped from, or left. Waits for the host's answer.
func bring_back(side: int) -> void:
	var before := refusals.size()
	sides[side].return_to_room(new_transport.call())
	await until(func() -> bool: return id(side) != &"" or refusals.size() > before)
	await settle()


## Waits until [param side] hosts and every one of [param others] found them.
func until_hosted_by(side: int, others: Array) -> void:
	await until(
		func() -> bool:
			return (
				sides[side].is_host()
				and others.all(
					func(o: int) -> bool: return id(o) != &"" and sides[o].room.host_id == id(side)
				)
			)
	)
	await settle()


## Sends a request from [param side] and waits until it's dealt with. Returns the
## [RefuseReasons] id.
func send(side: int, kind: StringName, data := {}) -> StringName:
	var before := refusals.size()
	sides[side].request(kind, data)
	await settle()
	return refusals.back()[2] if refusals.size() > before else RefuseReasons.NONE


## Waits until everything sent so far has arrived. Every client pings the host, which then answers
## them all. Messages arrive in order, so whatever was sent before a ping is dealt with by then.
func settle() -> void:
	_round += 1
	var clients := _echoes.filter(func(e: Echo) -> bool: return e.is_client())
	for echo: Echo in clients:
		echo.ping.rpc_id(1, _round)

	var host := _echoes[host()]
	await until(func() -> bool: return host.pings.count(_round) == clients.size())
	for echo: Echo in clients:
		host.pong.rpc_id(echo.multiplayer.get_unique_id(), _round)
	await until(func() -> bool: return clients.all(func(e: Echo) -> bool: return e.last == _round))


func until(condition: Callable) -> void:
	var start := Time.get_ticks_msec()
	while not condition.call():
		if Time.get_ticks_msec() - start > TIMEOUT_MS:
			push_error("Timed out waiting for a message")
			return
		await get_tree().process_frame


## The id of whoever is on [param side].
func id(side: int) -> StringName:
	return sides[side].my_id


## The player on [param side], in the host's GameManager.
func player(side: int) -> PlayerState:
	return GameManager.player_by_id(id(side))


func host_room() -> Room:
	return sides[host()].room


func view(side: int) -> GameView:
	return sides[side].view


## Gives [param role_ids] to sides 1, 2... and starts the game. The host is the Storyteller, and
## agrees with every default unless [param agrees] is false.
func start_game(role_ids: Array, agrees := true) -> void:
	for i in role_ids.size():
		var data := {"member": id(i + 1), "role": role_ids[i]}
		await send(storyteller(), RequestKinds.ASSIGN_ROLE, data)
	if await send(storyteller(), RequestKinds.START_GAME) != RefuseReasons.NONE:
		push_error("These roles can't start a game")
	if agrees:
		await confirm_all()


## The Storyteller answers the question that is waiting. Without [param answer], they agree with the
## default. Returns the [RefuseReasons] id.
func confirm(answer: Variant = null) -> StringName:
	var number: int = view(storyteller()).question()["number"]
	var data := {"question": number, "answer": answer}
	return await send(storyteller(), RequestKinds.CONFIRM, data)


func confirm_all() -> void:
	while not view(storyteller()).question().is_empty():
		await confirm()


## [method send] for something the Storyteller has to confirm, which they do, with every default.
func act(side: int, kind: StringName, data := {}) -> StringName:
	var reason := await send(side, kind, data)
	await confirm_all()
	return reason


## The Storyteller refuses the action that is waiting.
func send_back() -> StringName:
	var number: int = view(storyteller()).question()["number"]
	return await send(storyteller(), RequestKinds.SEND_BACK, {"question": number})


func next_phase(until_phase: StringName) -> void:
	var teller := storyteller()
	while view(teller).phase() != until_phase and view(teller).winner() == Winners.NONE:
		if await send(teller, RequestKinds.NEXT_PHASE) != RefuseReasons.NONE:
			push_error("The next phase was refused")
			return
		await confirm_all()


## Plays the night using only requests. [param picks] is who each side picks, by side.
func play_night(picks: Dictionary) -> void:
	var teller := storyteller()
	await send(teller, RequestKinds.WAKE_NEXT)
	while not view(teller).awake().is_empty():
		for side in sides.size():
			if side == teller or view(side).awake().is_empty():
				continue
			if view(side).awake()["pick_count"] == 0:
				await send(teller, RequestKinds.GIVE_INFO)
			else:
				var targets: Array = picks[side].map(id)
				await act(side, RequestKinds.PICK, {"targets": targets})
			await confirm_all()
		await send(teller, RequestKinds.WAKE_NEXT)


## Nominates and votes, starting anywhere in the day. Leaves the vote closed.
func vote(nominator: int, nominee: int, voters: Array) -> void:
	await next_phase(Phases.NOMINATIONS)
	await act(nominator, RequestKinds.NOMINATE, {"target": id(nominee)})
	for side: int in voters:
		await send(side, RequestKinds.RAISE_HAND)
	await send(storyteller(), RequestKinds.NEXT_PHASE)


func close() -> void:
	for side in sides:
		side.saved.forget()
		side._close_room()
		get_tree().set_multiplayer(null, side.get_parent().get_path())
	GameManager.reset()
	# What they left behind is freed at the end of the frame
	await get_tree().process_frame


func _add_side() -> NetworkScript:
	var number := sides.size()
	var root := Node.new()
	root.name = "Side%d" % number
	add_child(root)
	get_tree().set_multiplayer(SceneMultiplayer.new(), root.get_path())

	var network: NetworkScript = network_script.new()
	network.name = "Network"
	network.saved = SavedRoom.new(
		"user://test_%d_%d.cfg" % [OS.get_process_id(), get_instance_id() + number]
	)
	root.add_child(network)
	var echo := Echo.new()
	echo.name = "Echo"
	root.add_child(echo)
	_echoes.append(echo)
	network.refused.connect(
		func(kind: StringName, reason: StringName) -> void: refusals.append([number, kind, reason])
	)
	seen.append([])
	network.view_changed.connect(
		func() -> void:
			var entries := network.view.log_entries.map(
				func(e: LogEntry) -> Dictionary: return e.to_view()
			)
			seen[number].append({"state": network.view._state, "log": entries})
	)
	sides.append(network)
	return network
