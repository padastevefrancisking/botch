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
## How many can play (LOB-08). Never fewer than the seats that are taken.
var seat_count := RoomLimits.PLAYERS
## How long each phase lasts, for every game in this room (ST-02).
var phase_seconds: Dictionary[StringName, float] = Phases.DEFAULT_SECONDS.duplicate()
## Whether a game is going on. Nobody changes spots until it's over.
var is_playing := false
## Tells the games in this room apart. The one going on, or else the last one.
var game_id := 0
## How often a win in that game was undone. Whoever knows of fewer may believe in one of those, so
## the highest count is right.
var undone_wins := 0
## Who won the last game that ended here, a [Winners] id. Whoever was away can read it (PLAY-13).
var last_winner := Winners.NONE
## Whether the code stopped working, so nobody can join or return (NET-14). Only the host knows.
var is_closed := false
## What the Storyteller wrote about each player in this game (ST-01), by player id. Only on the
## host's computer, and never in [method to_view], because everyone gets that.
var notes: Dictionary[StringName, String] = {}

## The characters of people who were away for too long, by id, so they look the same if they return
## (LOB-09). Only on the host's computer.
var _old_looks: Dictionary[StringName, StringName] = {}


## Lets [param member] in with a free character (LOB-09), and gives them a spot: the Storyteller if
## they created the room, then a seat, or as a spectator when there is none. Returns a
## [RefuseReasons] id.
func join(member: Member) -> StringName:
	var wanted := member.display_name.strip_escapes().strip_edges().left(RoomLimits.NAME_LENGTH)
	if wanted.is_empty():
		return RefuseReasons.NAME_EMPTY

	var has_seat := can_sit()
	if not has_seat and spectators().size() >= RoomLimits.SPECTATORS:
		return RefuseReasons.ROOM_FULL

	member.display_name = _free_name(wanted)
	member.look = _look_for(member)
	self.members.append(member)
	if self.members.size() == 1:
		self.host_id = member.id
		self.storyteller_id = member.id
	elif has_seat:
		sit(member)
	return RefuseReasons.NONE


## [param member] is gone for good, along with their spot.
func leave(member: Member) -> void:
	if not member.is_online:
		_old_looks[member.id] = member.look
	stand_up(member)
	self.members.erase(member)


## [param member] lost their connection. Their spot is held (NET-06, NET-11), but whoever was only
## watching a game is simply gone.
func drop(member: Member) -> void:
	member.is_online = false
	if self.is_playing and spectators().has(member):
		leave(member)
	elif not self.is_playing and member.id == self.storyteller_id:
		_replace_absent_storyteller()


## [param member] is back, over a new connection.
func bring_back(member: Member, peer_id: int) -> void:
	member.peer_id = peer_id
	member.is_online = true


## Whether the game can't go on, because the Storyteller is away (NET-13).
func is_waiting() -> bool:
	var storyteller := member_by_id(self.storyteller_id)
	return self.is_playing and (storyteller == null or not storyteller.is_online)


## Back to the lobby, with everyone in the same spot. Roles are taken back.
func end_game() -> void:
	self.is_playing = false
	self.notes.clear()
	_clear_roles()
	_replace_absent_storyteller()


## The host is gone, and [param member] is the host now, back in the lobby (NET-08). Everyone else
## counts as absent until they have found the new host.
func take_over(member: Member) -> void:
	var old_host := member_by_id(self.host_id)
	if old_host != null and old_host != member:
		# Away, so that they get their character back if they return
		old_host.is_online = false
		leave(old_host)

	self.is_playing = false
	self.notes.clear()
	_clear_roles()
	self.host_id = member.id
	for m in self.members:
		m.is_online = m == member


## Whether there is a free seat to take.
func can_sit() -> bool:
	return not self.is_playing and self.game_setup.seats.size() < self.seat_count


## Gives [param member] the last seat. Check [method can_sit] first.
func sit(member: Member) -> void:
	stand_up(member)
	self.game_setup.add_seat(Seat.new(member.id, member.display_name))


## [param member] gives up their seat, or being the Storyteller, and watches instead. Without the
## Storyteller the roles are taken back, because they may play next and know them all.
func stand_up(member: Member) -> void:
	if self.storyteller_id == member.id:
		self.storyteller_id = &""
		_clear_roles()

	var seat := seat_of(member)
	if seat != null:
		self.game_setup.remove_seat(seat)


## Makes [param member] the Storyteller. Whoever was before swaps places with them, so they get the
## same seat, or watch (LOB-02).
func give_storyteller(member: Member) -> void:
	var old := member_by_id(self.storyteller_id)
	var position := self.game_setup.seats.find(seat_of(member))
	if old != null:
		stand_up(old)
	stand_up(member)

	self.storyteller_id = member.id
	if old != null and position >= 0:
		sit(old)
		self.game_setup.move_seat(seat_of(old), position)


## Whether the game can begin: everyone it needs is here, someone tells the story, and the roles are
## ready.
func can_start() -> bool:
	if self.is_playing or self.storyteller_id == &"" or not self.game_setup.can_start():
		return false
	return needed_but_absent().is_empty()


## The players and the Storyteller who are away. Nobody waits for a spectator (LOB-03).
func needed_but_absent() -> Array[Member]:
	var watching := spectators()
	return self.members.filter(
		func(m: Member) -> bool: return not m.is_online and not watching.has(m)
	)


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
		"game_id": self.game_id,
		"undone_wins": self.undone_wins,
		"last_winner": self.last_winner,
		"seat_count": self.seat_count,
		"phase_seconds": self.phase_seconds,
		"members": people,
		"seats": self.game_setup.seats.map(func(s: Seat) -> StringName: return s.player_id),
	}


## Becomes a copy of the host's room, from its [method to_view].
func load_view(view: Dictionary) -> void:
	self.code = view["code"]
	self.host_id = view["host"]
	self.storyteller_id = view["storyteller"]
	self.is_playing = view["is_playing"]
	# A host with an older build of this version doesn't send these
	self.game_id = view.get("game_id", 0)
	self.undone_wins = view.get("undone_wins", 0)
	self.last_winner = view.get("last_winner", Winners.NONE)
	self.seat_count = view["seat_count"]
	self.phase_seconds.assign(view["phase_seconds"])

	self.members.clear()
	for entry: Dictionary in view["members"]:
		var member := Member.new(entry["id"], entry["name"])
		member.look = entry["look"]
		member.is_online = entry["is_online"]
		self.members.append(member)

	self.game_setup = GameSetup.new()
	for id: StringName in view["seats"]:
		self.game_setup.add_seat(Seat.new(id, member_by_id(id).display_name))


## The one [param member] had before if they were away, or else a random one. The ones that others
## may come back for are only given out when nothing else is left.
func _look_for(member: Member) -> StringName:
	var free := Looks.not_taken(self.members)
	var old: StringName = _old_looks.get(member.id, &"")
	_old_looks.erase(member.id)
	if free.has(old):
		return old

	var kept := _old_looks.values()
	var unclaimed := free.filter(func(l: StringName) -> bool: return not kept.has(l))
	return (free if unclaimed.is_empty() else unclaimed).pick_random()


## In the lobby, the Storyteller's spot isn't held while they are away (LOB-02). They can play.
func _replace_absent_storyteller() -> void:
	var storyteller := member_by_id(self.storyteller_id)
	if storyteller == null or storyteller.is_online:
		return

	stand_up(storyteller)
	if can_sit():
		sit(storyteller)


## Takes back the roles given out so far. A game that is going on keeps them, as undo needs them.
func _clear_roles() -> void:
	if self.is_playing:
		return
	for seat in self.game_setup.seats:
		seat.role = null


## [param wanted], or "Ana (2)" if there is already an Ana (NET-12).
func _free_name(wanted: String) -> String:
	var taken := self.members.map(func(m: Member) -> String: return m.display_name.to_lower())
	var out := wanted
	var number := 2
	while taken.has(out.to_lower()):
		out = "%s (%d)" % [wanted, number]
		number += 1
	return out
