class_name Room
extends RefCounted

## Who is in the room, and where: the Storyteller, the seats, and everyone else watching. The host
## has the real one, and everyone else a copy made with [method load_view].

## What others type to join.
var code := ""
var host_id: StringName
## Empty when nobody is the Storyteller.
var storyteller_id: StringName
## In join order, which decides the next host (NET-08).
var members: Array[Member] = []
## The seats, in order. Only the host's copy has the roles.
var game_setup := GameSetup.new()
## Whether a game is going on. Nobody changes spots until it's over.
var is_playing := false


## Lets [param member] in and gives them a spot: the Storyteller if they created the room, then a
## seat, or as a spectator when there is none. Returns a [RefuseReasons] id.
func join(member: Member) -> StringName:
	var wanted := member.display_name.strip_escapes().strip_edges().left(RoomLimits.NAME_LENGTH)
	if wanted.is_empty():
		return RefuseReasons.NAME_EMPTY

	var has_seat := can_sit()
	if not has_seat and spectators().size() >= RoomLimits.SPECTATORS:
		return RefuseReasons.ROOM_FULL

	member.display_name = _free_name(wanted)
	self.members.append(member)
	if self.members.size() == 1:
		self.host_id = member.id
		self.storyteller_id = member.id
	elif has_seat:
		sit(member)
	return RefuseReasons.NONE


## [param member] is gone for good, along with their spot.
func leave(member: Member) -> void:
	stand_up(member)
	self.members.erase(member)


## [param member] lost their connection. Mid-game, the Storyteller and the players keep their spot
## (NET-06). Anyone else is simply gone.
func drop(member: Member) -> void:
	if self.is_playing and not spectators().has(member):
		member.is_online = false
	else:
		leave(member)


## Whether there is a free seat to take.
func can_sit() -> bool:
	return not self.is_playing and self.game_setup.seats.size() < RoomLimits.PLAYERS


## Gives [param member] the last seat. Check [method can_sit] first.
func sit(member: Member) -> void:
	stand_up(member)
	self.game_setup.add_seat(Seat.new(member.id, member.display_name))


## [param member] gives up their seat, or being the Storyteller, and watches instead.
func stand_up(member: Member) -> void:
	if self.storyteller_id == member.id:
		self.storyteller_id = &""

	var seat := seat_of(member)
	if seat != null:
		self.game_setup.remove_seat(seat)


## Makes [param member] the Storyteller. Whoever was before is now a spectator.
func give_storyteller(member: Member) -> void:
	stand_up(member)
	self.storyteller_id = member.id


## Whether the game can begin: someone tells the story, and the roles are ready.
func can_start() -> bool:
	return not self.is_playing and self.storyteller_id != &"" and self.game_setup.can_start()


## Whether the host plays, so their computer knows roles they shouldn't. Everyone is warned
## (LOB-02).
func has_playing_host() -> bool:
	var host := member_by_id(self.host_id)
	return host != null and seat_of(host) != null


func member_by_id(id: StringName) -> Member:
	for m in self.members:
		if m.id == id:
			return m
	return null


## Null if they haven't joined yet, or have dropped: an old connection can't speak for anyone.
func member_by_peer(peer_id: int) -> Member:
	for m in self.members:
		if m.peer_id == peer_id and m.is_online:
			return m
	return null


## Null if they don't play.
func seat_of(member: Member) -> Seat:
	for s in self.game_setup.seats:
		if s.player_id == member.id:
			return s
	return null


func spectators() -> Array[Member]:
	return self.members.filter(
		func(m: Member) -> bool: return m.id != self.storyteller_id and seat_of(m) == null
	)


## What everyone in the room may see. Roles are never in it.
func to_view() -> Dictionary:
	var people := self.members.map(func(m: Member) -> Dictionary: return m.to_view())
	return {
		"code": self.code,
		"host": self.host_id,
		"storyteller": self.storyteller_id,
		"is_playing": self.is_playing,
		"members": people,
		"seats": self.game_setup.seats.map(func(s: Seat) -> StringName: return s.player_id),
	}


## Becomes a copy of the host's room, from its [method to_view].
func load_view(view: Dictionary) -> void:
	self.code = view["code"]
	self.host_id = view["host"]
	self.storyteller_id = view["storyteller"]
	self.is_playing = view["is_playing"]

	self.members.clear()
	for entry: Dictionary in view["members"]:
		var member := Member.new(entry["id"], entry["name"])
		member.is_online = entry["is_online"]
		self.members.append(member)

	self.game_setup = GameSetup.new()
	for id: StringName in view["seats"]:
		self.game_setup.add_seat(Seat.new(id, member_by_id(id).display_name))


## [param wanted], or "Ana (2)" if there is already an Ana (NET-12).
func _free_name(wanted: String) -> String:
	var taken := self.members.map(func(m: Member) -> String: return m.display_name.to_lower())
	var out := wanted
	var number := 2
	while taken.has(out.to_lower()):
		out = "%s (%d)" % [wanted, number]
		number += 1
	return out
