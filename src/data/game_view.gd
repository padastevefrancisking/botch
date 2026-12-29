# gdlint:disable=max-public-methods
class_name GameView
extends RefCounted

## What this person knows about the game, as sent by the host's [ViewSender]. Screens read this, and
## never [GameManager], which is empty on everyone's computer but the host's.

## Everything they may read so far, in order. Their private info is in here too.
var log_entries: Array[LogEntry] = []
## Whether we may have missed something, until the whole log is here. True for a new game, after we
## lost the connection, and between the parts of a long log.
var is_catching_up := true

var _state := {}
var _timer := {}
var _timer_received_ms := 0


## Takes in one message from [method ViewSender.news_for].
func apply(news: Dictionary) -> void:
	if news.has("state"):
		_state = news["state"]
	if news.has("timer"):
		_timer = news["timer"]
		_timer_received_ms = Time.get_ticks_msec()
	if news.has("log"):
		self.log_entries.resize(news["log_start"])
		for view: Dictionary in news["log"]:
			self.log_entries.append(LogEntry.from_view(view))
		# A long one comes in parts
		self.is_catching_up = self.log_entries.size() < news["log_size"]


func phase() -> StringName:
	return _state.get("phase", Phases.SETUP)


func night_number() -> int:
	return _state.get("night", 0)


## A [Winners] id.
func winner() -> StringName:
	return _state.get("winner", Winners.NONE)


## The role they think they have. Empty if they don't play.
func role_id() -> StringName:
	return _state.get("role", &"")


## In seat order: "id", "name", "alive", "departed", "has_ghost_vote", and "role", which is empty
## until the Storyteller reveals it after the game.
func players() -> Array:
	return _state.get("players", [])


## One entry of [method players], or empty if there is no such player.
func player(id: StringName) -> Dictionary:
	for p: Dictionary in players():
		if p["id"] == id:
			return p
	return {}


## Who will be executed if nothing changes, or empty.
func on_block() -> StringName:
	return _state.get("on_block", &"")


## The vote going on: "nominee", "nominator" and "hands". Empty if there is none.
func vote() -> Dictionary:
	return _state.get("vote", {})


## By day, from [method Day.to_view]: "nominators", "nominees", "needed" and "will_be_executed".
## Empty otherwise.
func day() -> Dictionary:
	return _state.get("day", {})


## Who is awake: "player", "pick_count", and "targets" they may pick. Empty while asleep. The
## Storyteller sees it for everyone.
func awake() -> Dictionary:
	return _state.get("awake", {})


## Who still has to wake tonight after whoever is awake, in order. Empty for everyone but the
## Storyteller.
func to_wake() -> Array:
	return _state.get("to_wake", [])


## Every player's page, from [GrimoireEntry]. Only for the Storyteller until every
## role is revealed.
func grimoire() -> Array:
	return _state.get("grimoire", [])


## A player's action that waits for the Storyteller, from [method GameAction.to_view]. Everyone sees
## a nomination or a claim, but only the picker and the Storyteller see a pick. Empty if there is
## none. If it disappears and nothing happened, it was sent back.
func waiting() -> Dictionary:
	return _state.get("waiting", {})


## What the Storyteller has to answer now, from [method Question.to_view] with its "number". Empty
## if there is nothing, and for everyone else.
func question() -> Dictionary:
	return _state.get("question", {})


## What the Storyteller's undo would take back, from [method History.next_undo]. Empty if there is
## nothing, and for everyone else.
func undo() -> Dictionary:
	return _state.get("undo", {})


## Role ids by member id, while the Storyteller sets the game up. Empty for everyone else.
func setup_roles() -> Dictionary:
	return _state.get("setup_roles", {})


## Whether this phase has a timer. If it does and [method time_left] is 0, time is up (ST-03).
func has_timer() -> bool:
	return _timer.get("has_timer", false)


func is_timer_paused() -> bool:
	return _timer.get("is_paused", false)


## Whether the time ran out while we counted down. False if it was already up when we were told.
func has_run_out() -> bool:
	return _timer.get("time_left", 0.0) > 0 and time_left() <= 0


## Seconds left, counted down here so the host doesn't have to keep sending it.
func time_left() -> float:
	var left: float = _timer.get("time_left", 0.0)
	if not is_timer_paused():
		left -= (Time.get_ticks_msec() - _timer_received_ms) / 1000.0
	return maxf(left, 0.0)
