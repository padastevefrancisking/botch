class_name OneOfForm
extends InfoForm
## Form for "one of these players is <reveal>". True when exactly one shown player matches.
## It can also say "none in play". The ability passes what may be said; the Storyteller picks.

## What may be said. A healthy receiver's list holds only what can be shown truthfully.
var reveals: Array[Reveal]
## Who may be shown: everyone but the receiver.
var players: Array[PlayerState] = []
## How many players to show.
var shown: int
## What "none in play" is about, such as the Outsider team. Null if that can't be said.
var none_of: Reveal

var picked: Reveal
var picked_players: Array[PlayerState] = []
var picked_none := false

## How each player looks to the receiver. Asked once, so the answers can't change.
var _seen: Dictionary[PlayerState, ApparentRoleQuery] = {}


## [param candidates] is everything the ability could say, true or not.
func _init(
	p_receiver: PlayerState, candidates: Array[Reveal], p_shown: int, p_none_of: Reveal = null
) -> void:
	super(p_receiver)
	none_of = p_none_of

	# Anyone but the receiver can be shown. A small game may have fewer players than asked for
	players = GameManager.players.filter(
		func(p: PlayerState) -> bool: return p.id != self.receiver.id
	)
	shown = mini(p_shown, players.size())

	# Ask how each player looks, before anything below needs to know
	for p in players:
		var query := ApparentRoleQuery.new(p, self.receiver)
		_seen[p] = GameManager.ask(query) as ApparentRoleQuery

	# A poisoned receiver may be told any candidate, a healthy one only those that can be true
	reveals = candidates.filter(
		func(r: Reveal) -> bool: return _poisoned or not _true_group(r).is_empty()
	)

	# Start on a ready answer, in case the Storyteller changes nothing
	pick_default()


## Who in [param among] looks like [param reveal]. Shows the Storyteller what's true.
func matches(reveal: Reveal, among: Array[PlayerState] = players) -> Array[PlayerState]:
	return among.filter(func(p: PlayerState) -> bool: return reveal.fits(_seen[p]))


## Sets the Storyteller's answer. Doesn't check it: [method is_valid] does.
func pick(p_reveal: Reveal, p_players: Array[PlayerState]) -> void:
	self.picked = p_reveal
	self.picked_players = p_players.duplicate()
	self.picked_none = false


## Sets the answer to "none in play". Only allowed if [method can_say_none].
func pick_none() -> void:
	self.picked = null
	self.picked_players = []
	self.picked_none = true


## Whether "none in play" may be picked: when it's true, or as a lie to a poisoned receiver.
func can_say_none() -> bool:
	return none_of != null and (_poisoned or matches(none_of).is_empty())


func pick_default() -> void:
	# The first reveal that can be shown truthfully
	for reveal in self.reveals:
		var group := _true_group(reveal)
		if not group.is_empty():
			self.pick(reveal, group)
			return

	# Nobody to point at, so "none in play" is the truth
	if none_of != null and matches(none_of).is_empty():
		pick_none()
		return

	# Nothing is true, so start a poisoned receiver on a false answer
	if not reveals.is_empty():
		pick(reveals[0], players.slice(0, shown))


func kind() -> StringName:
	return InfoKinds.ONE_OF


func needs_storyteller() -> bool:
	# With players to spare, each reveal can be shown in more than one way
	var ways := 2 if players.size() > shown else 1
	var answers := reveals.size() * ways + (1 if can_say_none() else 0)
	return answers > 1


func is_true() -> bool:
	if picked_none:
		return matches(none_of).is_empty()
	return matches(picked, picked_players).size() == 1


## "seen" is the role each player looks like, so the Storyteller knows what's true.
func options_view() -> Dictionary:
	var seen_ids := {}
	for p in players:
		seen_ids[p.id] = _seen[p].role_id

	return {
		"none_of": none_of.id() if none_of != null else &"",
		"reveals": reveals.map(func(r: Reveal) -> StringName: return r.id()),
		"players": PlayerState.ids(players),
		"seen": seen_ids,
		"shown": shown,
		"can_say_none": can_say_none(),
	}


## An answer has "reveal", its id, and "players", a list of ids. Or only "none", which is true.
func take(answer: Variant) -> bool:
	if not answer is Dictionary:
		return false
	if answer.get("none") is bool and answer["none"]:
		pick_none()
		return true

	var ids: Variant = answer.get("players")
	if not ids is Array:
		return false

	var chosen: Array[PlayerState] = []
	for id: Variant in ids:
		chosen.append(GameManager.player_by_id(StringName(id)) if Answers.is_text(id) else null)
	pick(Answers.reveal(answer, "reveal", reveals), chosen)
	return true


func to_info() -> Info:
	if picked_none:
		# No players listed means everyone in play
		var everyone: Array[PlayerState] = []
		return CountInfo.new(receiver, none_of, 0, everyone)

	# Seat order, so the order doesn't give away who the match is
	var among := picked_players.duplicate()
	among.sort_custom(func(a: PlayerState, b: PlayerState) -> bool: return a.seat_no < b.seat_no)
	return OneOfInfo.new(receiver, picked, among)


func _is_on_offer() -> bool:
	if picked_none:
		return can_say_none()

	# The reveal must be on offer, shown with the right number of different players
	if picked == null or not picked.is_in(reveals) or picked_players.size() != shown:
		return false
	for p in picked_players:
		if not players.has(p) or picked_players.count(p) > 1:
			return false
	return true


## One real match, then enough players who don't match. Empty if that can't be done.
## Only a starting point: the Storyteller may show any other players instead.
func _true_group(reveal: Reveal) -> Array[PlayerState]:
	var real := matches(reveal)
	var decoys := self.players.filter(func(p: PlayerState) -> bool: return not real.has(p))

	# One place goes to the match, so take only as many decoys as are left
	var out: Array[PlayerState] = []
	if not real.is_empty() and decoys.size() >= self.shown - 1:
		out.append(real[0])
		out.append_array(decoys.slice(0, self.shown - 1))
	return out
