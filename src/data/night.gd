class_name Night
extends RefCounted

## One night: who is awake, and who still has to wake. [GameManager] starts a new one each dusk. The
## Storyteller calls [method wake_next] and [method act] until nobody is left to wake.

## With fewer players than this, evil doesn't learn each other (RULE-15).
const EVIL_INFO_PLAYERS := 7

## Who is awake right now, or null.
var current: PlayerState
## Who died tonight, in order.
var deaths: Array[PlayerState] = []

## The roles that haven't had their turn yet, in order. Each is looked up when its turn comes, so
## whoever died tonight stays asleep, and a new Imp doesn't get a second turn.
var _left: Array[StringName] = []


func _init(first_night := false) -> void:
	_left.assign(NightOrder.FIRST_NIGHT if first_night else NightOrder.OTHER_NIGHTS)


## Wakes the next player, skipping roles nobody can wake for. [member current] is null afterwards
## if the night is over.
func wake_next() -> void:
	self.current = null

	# An attack may have ended the game
	while self.current == null and not _left.is_empty() and Phases.is_night(GameManager.phase):
		self.current = NightOrder.who_wakes(GameManager.players, _left.pop_front())


## Who would still wake after [member current] if nothing changes, in order.
func still_to_wake() -> Array[PlayerState]:
	var out: Array[PlayerState] = []
	for role_id in _left:
		var player := NightOrder.who_wakes(GameManager.players, role_id)
		if player != null:
			out.append(player)
	return out


## Whether the player who is awake may pick [param targets]: the right number, all different, and
## all allowed by their ability.
func can_pick(targets: Array[PlayerState]) -> bool:
	# The Storyteller may end the night, or the game, while someone is still awake
	if self.current == null or not Phases.is_night(GameManager.phase):
		return false
	if targets.size() != self.current.ability.target_count():
		return false

	return targets.all(
		func(t: PlayerState) -> bool:
			return targets.count(t) == 1 and self.current.ability.can_target(t)
	)


## The player who is awake uses their ability on [param targets], then goes back to sleep. Leave
## the list empty for roles that don't pick anyone. Does nothing if the pick isn't allowed.
func act(targets: Array[PlayerState] = []) -> void:
	if not can_pick(targets):
		return

	# Asleep first, so nobody acts twice
	var player := self.current
	self.current = null
	if not targets.is_empty():
		EventBus.player_picked.emit(player.id, PlayerState.ids(targets))

	# A poisoned Monk still woke and picked, so they can't tell, but nothing happens
	if GameManager.can_act(player):
		player.ability.act(targets)


## Tells the evil players about each other, and gives the Demon their bluffs (RULE-10). Someone may
## have left already, but the number of players is the one the game started with.
func tell_evil() -> void:
	if GameManager.players.size() < EVIL_INFO_PLAYERS:
		return

	for p in GameManager.players:
		if p.is_evil() and not p.departed:
			GameManager.tell(EvilForm.new(p))
