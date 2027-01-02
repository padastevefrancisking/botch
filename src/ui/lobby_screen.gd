class_name LobbyScreen
extends Control

## Everyone in the room before the game: who plays, who tells the story and who watches (LOB-01).
## Roles come from [member Network.view], which only has them for the Storyteller. The host's own
## [member Network.room] has them too, but the host may be a player, so never read them from there.

const PLAYING_HOST := "The host is playing, and their computer knows every role."
const ONE_FOR_ALL := "Tip: you host and tell the story. If you lose your connection, the game ends."
const BROWSER_HOST := (
	"Keep this tab in view, because a hidden tab pauses the game for everyone. "
	+ "If you lose your connection, it ends."
)
const ROOM_CLOSED := "This room is closed: nobody can join or return. Open a new one to play again."
const TO_WATCHING := "To watching"
const TO_SEAT := "Give a seat"

@export var code_label: Label
@export var copy_button: Button
## Opens [member look_picker].
@export var look_button: Button
@export var look_figure: LookFigure
## Opens [member phase_lengths].
@export var phases_button: Button
@export var settings_button: Button
@export var leave_button: Button
@export var players_count: Label
## Change the number of seats, for the Storyteller (LOB-08).
@export var fewer_button: Button
@export var more_button: Button
@export var players: MemberList
@export var storyteller: MemberList
@export var spectators: MemberList
## The Storyteller and the spectators, which make way for the roles or the characters.
@export var people: Array[Control]
@export var role_picker: RolePicker
@export var look_picker: LookPicker
## What can be done with whoever is chosen.
@export var chosen_panel: Control
@export var chosen_label: Label
## Between playing and watching, for the Storyteller.
@export var move_button: Button
@export var give_button: Button
@export var remove_button: Button
## A warning or tip about who hosts.
@export var host_notice: Label
@export var message: Label
## Why the game can't start yet, or who we're waiting for.
@export var status: Label
@export var seat_button: Button
@export var deal_button: Button
@export var shuffle_button: Button
@export var start_button: Button
@export var phase_lengths: PhaseLengths
@export var confirm: ConfirmPanel

## Tests replace this. Browsers pause a game that nobody can see, and with it the room (NET-16).
var is_in_browser := OS.has_feature("web")

var _network: Main.NetworkScript
var _chosen: StringName
var _is_choosing_look := false
## Whether the Storyteller chose any of the roles themselves since they were last dealt.
var _has_picked_roles := false


func setup(network: Main.NetworkScript) -> void:
	_network = network
	copy_button.pressed.connect(_on_copy)
	look_button.pressed.connect(_on_look_button)
	phases_button.pressed.connect(phase_lengths.open)
	phase_lengths.length_chosen.connect(_on_length_chosen)
	leave_button.pressed.connect(_network.leave_room)
	seat_button.pressed.connect(_on_seat)
	deal_button.pressed.connect(_on_deal)
	shuffle_button.pressed.connect(_ask.bind(RequestKinds.SHUFFLE_ROLES))
	start_button.pressed.connect(_ask.bind(RequestKinds.START_GAME))
	fewer_button.pressed.connect(_on_seat_count.bind(-1))
	more_button.pressed.connect(_on_seat_count.bind(1))
	move_button.pressed.connect(_on_move)
	give_button.pressed.connect(_on_give)
	remove_button.pressed.connect(_on_remove)
	for list: MemberList in [players, storyteller, spectators]:
		list.chosen.connect(_on_chosen)
	players.move_wanted.connect(_on_move_wanted)
	role_picker.role_chosen.connect(_on_role_chosen)
	role_picker.closed.connect(_on_role_picker_closed)
	look_picker.look_chosen.connect(_on_look_chosen)
	look_picker.closed.connect(_on_look_button)


func open() -> void:
	_chosen = &""
	_is_choosing_look = false
	_has_picked_roles = false
	message.text = ""
	phase_lengths.hide()
	confirm.hide()


func refresh() -> void:
	var room := _network.room
	code_label.text = room.code
	_show_people(room)
	_show_chosen(room)
	_show_looks(room)
	phase_lengths.update(room.phase_seconds, _is_storyteller())

	var problem := _start_problem(room)
	status.text = problem
	if problem == "" and not _is_storyteller():
		var teller := room.member_by_id(room.storyteller_id)
		status.text = "Waiting for %s to start the game." % teller.display_name

	host_notice.text = "\n".join(_host_notices(room))

	seat_button.visible = not _is_storyteller()
	seat_button.text = "Watch instead" if _is_seated(room) else "Take a seat"
	seat_button.disabled = not _is_seated(room) and not room.can_sit()
	deal_button.visible = _is_storyteller()
	deal_button.disabled = Bag.counts_for(room.game_setup.seats.size(), []).is_empty()
	shuffle_button.visible = _is_storyteller()
	shuffle_button.disabled = _network.view.setup_roles().is_empty()
	start_button.visible = _is_storyteller()
	start_button.disabled = problem != ""


func _host_notices(room: Room) -> PackedStringArray:
	var out := PackedStringArray()
	if room.has_playing_host():
		out.append(PLAYING_HOST)
	if room.is_closed:
		out.append(ROOM_CLOSED)
	elif _network.is_host() and is_in_browser:
		out.append(BROWSER_HOST)
	elif _network.is_host() and _is_storyteller():
		out.append(ONE_FOR_ALL)
	return out


func show_message(text: String) -> void:
	message.text = text


func show_refusal(text: String) -> void:
	message.text = text
	UiTween.wobble(message)


func _is_storyteller() -> bool:
	return _network.my_id == _network.room.storyteller_id


func _is_seated(room: Room) -> bool:
	return room.seat_of(room.member_by_id(_network.my_id)) != null


func _show_people(room: Room) -> void:
	var seated: Array[Member] = []
	for seat in room.game_setup.seats:
		seated.append(room.member_by_id(seat.player_id))
	var tellers: Array[Member] = []
	if room.storyteller_id != &"":
		tellers.append(room.member_by_id(room.storyteller_id))

	players.can_reorder = _is_storyteller()
	players_count.text = "%d of %d" % [seated.size(), room.seat_count]
	fewer_button.visible = _is_storyteller()
	fewer_button.disabled = room.seat_count <= maxi(seated.size(), RoomLimits.MIN_PLAYERS)
	more_button.visible = _is_storyteller()
	more_button.disabled = room.seat_count >= RoomLimits.PLAYERS
	_fill(players, seated)
	_fill(storyteller, tellers)
	_fill(spectators, room.spectators())


func _fill(list: MemberList, members: Array[Member]) -> void:
	list.update(members)
	for i in members.size():
		var member := members[i]
		var row := list.row(member.id)
		var seat := i + 1 if list == players else 0
		row.show_member(member, _tags(member), seat, _role_name(member))
		# Only the host and the Storyteller can do something with people
		row.disabled = not _can_give()
		row.set_pressed_no_signal(member.id == _chosen)


func _tags(member: Member) -> PackedStringArray:
	var out := PackedStringArray()
	if member.id == _network.my_id:
		out.append("you")
	if member.id == _network.room.host_id:
		out.append("host")
	if not member.is_online:
		out.append("reconnecting")
	return out


func _role_name(member: Member) -> String:
	var id: StringName = _network.view.setup_roles().get(member.id, &"")
	return RoleDef.load_by_id(id).display_name if id != &"" else ""


func _can_give() -> bool:
	return _network.is_host() or _is_storyteller()


func _show_chosen(room: Room) -> void:
	var member := room.member_by_id(_chosen)
	if member == null or not _can_give():
		_chosen = &""
	chosen_panel.visible = _chosen != &""
	if chosen_panel.visible:
		chosen_label.text = member.display_name
		var is_seated := room.seat_of(member) != null
		move_button.visible = _is_storyteller() and _chosen != room.storyteller_id
		move_button.text = TO_WATCHING if is_seated else TO_SEAT
		move_button.disabled = not is_seated and not room.can_sit()
		give_button.disabled = _chosen == room.storyteller_id or not member.is_online
		remove_button.visible = _network.is_host() and _chosen != _network.my_id
	_show_role_picker()
	# The list of roles needs the height, and has the name on top
	chosen_label.visible = not role_picker.visible


## Only for the Storyteller, and only while a player is chosen.
func _show_role_picker() -> void:
	var setup := _setup_we_know()
	var index := setup.seats.find_custom(func(s: Seat) -> bool: return s.player_id == _chosen)
	role_picker.visible = _is_storyteller() and index >= 0
	if role_picker.visible:
		role_picker.update(setup, setup.seats[index])


func _show_looks(room: Room) -> void:
	look_figure.look = room.member_by_id(_network.my_id).look
	look_picker.visible = _is_choosing_look
	look_picker.update(room.members, _network.my_id)
	for panel in people:
		panel.visible = not role_picker.visible and not look_picker.visible


## Why the game can't start (LOB-03), or empty if nothing is in the way. Only the Storyteller hears
## about the roles.
func _start_problem(room: Room) -> String:
	if room.storyteller_id == &"":
		return "The host has to choose a Storyteller."

	var count := room.game_setup.seats.size()
	if count < RoomLimits.MIN_PLAYERS:
		var missing := RoomLimits.MIN_PLAYERS - count
		return "%d more %s needed." % [missing, "player is" if missing == 1 else "players are"]

	var away := room.needed_but_absent()
	if not away.is_empty():
		return "Waiting for %s to reconnect." % away[0].display_name
	return _role_problem() if _is_storyteller() else ""


func _role_problem() -> String:
	var setup := _setup_we_know()
	if setup.can_start():
		return ""
	if setup.roles().is_empty():
		return "Give out the roles first."

	var without := setup.seats.filter(func(s: Seat) -> bool: return s.role == null)
	if without.size() == 1:
		return "%s has no role yet." % without[0].display_name
	if not without.is_empty():
		return "%d players have no role yet." % without.size()
	return "The teams don't add up for %d players." % setup.seats.size()


## The seats with the roles we were told about, so the rules can check them here too.
func _setup_we_know() -> GameSetup:
	var known := _network.view.setup_roles()
	var out := GameSetup.new()
	for seat in _network.room.game_setup.seats:
		var copy := Seat.new(seat.player_id, seat.display_name)
		if known.has(seat.player_id):
			copy.role = RoleDef.load_by_id(known[seat.player_id])
		out.add_seat(copy)
	return out


func _ask(kind: StringName, data := {}) -> void:
	show_message("")
	_network.request(kind, data)


func _on_copy() -> void:
	DisplayServer.clipboard_set(_network.room.code)
	show_message("Copied the code.")


func _on_seat() -> void:
	var is_seated := _is_seated(_network.room)
	_ask(RequestKinds.LEAVE_SEAT if is_seated else RequestKinds.TAKE_SEAT)


func _on_seat_count(by: int) -> void:
	_ask(RequestKinds.SET_SEAT_COUNT, {"count": _network.room.seat_count + by})


func _on_move() -> void:
	var is_seated := _network.room.seat_of(_network.room.member_by_id(_chosen)) != null
	var kind := RequestKinds.LEAVE_SEAT if is_seated else RequestKinds.TAKE_SEAT
	_ask(kind, {"member": _chosen})


## Clicking the same person again lets go of them.
func _on_chosen(member_id: StringName) -> void:
	_chosen = &"" if _chosen == member_id else member_id
	_is_choosing_look = false
	refresh()


## Opens the characters, or closes them again.
func _on_look_button() -> void:
	_chosen = &""
	_is_choosing_look = not _is_choosing_look
	refresh()


func _on_look_chosen(look: StringName) -> void:
	_ask(RequestKinds.SET_LOOK, {"look": look})


func _on_role_chosen(role_id: StringName) -> void:
	_has_picked_roles = true
	_ask(RequestKinds.ASSIGN_ROLE, {"member": _chosen, "role": role_id})


func _on_role_picker_closed() -> void:
	_on_chosen(_chosen)


func _on_move_wanted(member_id: StringName, position: int) -> void:
	_ask(RequestKinds.MOVE_SEAT, {"member": member_id, "position": position})


func _on_length_chosen(phase: StringName, seconds: float) -> void:
	_ask(RequestKinds.SET_PHASE_SECONDS, {"phase": phase, "seconds": seconds})


func _on_deal() -> void:
	if _has_picked_roles and not _network.view.setup_roles().is_empty():
		confirm.ask("Replace the roles you picked with random ones?", "Deal", _deal)
	else:
		_deal()


func _deal() -> void:
	_has_picked_roles = false
	_ask(RequestKinds.RANDOM_ROLES)


func _on_remove() -> void:
	var text := "Remove %s from the room? They can join again with the code." % chosen_label.text
	confirm.ask(text, "Remove", _ask.bind(RequestKinds.REMOVE_MEMBER, {"member": _chosen}))


func _on_give() -> void:
	var give := _ask.bind(RequestKinds.GIVE_STORYTELLER, {"member": _chosen})
	if _network.view.setup_roles().is_empty():
		give.call()
		return
	var text := "Make %s the Storyteller? The roles will be taken back." % chosen_label.text
	confirm.ask(text, "Make Storyteller", give)
