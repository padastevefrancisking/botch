class_name Ability
extends Resource

## What a role does. Each role overrides only the functions it needs, and each player gets their own
## copy from [GameManager]. Read rules and change the game through [GameManager], not directly.


## A signal this ability listens to, kept so [method stop_listening] can disconnect it.
class Connection:
	var sig: Signal
	var handler: Callable

	func _init(p_sig: Signal, p_handler: Callable) -> void:
		self.sig = p_sig
		self.handler = p_handler


## Who has this ability. Null on the original in the [RoleDef].
var me: PlayerState
var _connections: Array[Connection] = []


## How many players this ability picks at night.
func target_count() -> int:
	return 0


## Whether [param _target] is a legal pick tonight.
func can_target(_target: PlayerState) -> bool:
	return true


## How many Outsiders this role adds at setup, each replacing a Townsfolk. Asked before the game
## starts, so [member me] is still null.
func extra_outsiders() -> int:
	return 0


## Makes the choices this role needs before the first night, such as the Drunk's shown role. Called
## once, by [method GameManager.prepare], when everyone has their role.
func prepare() -> void:
	pass


## True if the ability is used by day, through [method GameManager.claim_day_ability], as the
## Slayer's is.
func acts_by_day() -> bool:
	return false


## True for abilities that only learn things. A poisoned info ability still acts,
## but what it learns may be false. Any other poisoned ability fails.
func gives_info() -> bool:
	return false


## True if what this ability learns may be false even while healthy, as for the Drunk.
func may_learn_false() -> bool:
	return false


## True if the ability still affects the game after death, such as how a Recluse registers. For
## waking at night, see [method wakes].
func works_when_dead() -> bool:
	return false


## Whether they wake at their turn in the night order. The living do, unless the role says
## otherwise: the Ravenkeeper only wakes on the night they die.
func wakes() -> bool:
	return self.me.alive


## Uses the ability on the picked players, at night or by day for the Slayer.
func act(_target: Array[PlayerState]) -> void:
	pass


## Changes the answer to [param _query], such as preventing an attack. Called by
## [method GameManager.ask] for every query, so check its type first. Skipped while poisoned,
## and while dead unless [method works_when_dead].
func modify(_query: Query) -> void:
	pass


## Which side wins because of this ability, a [Winners] id. [WinCheck] doesn't call it while the
## owner is poisoned, but does when they're dead, so check [member me] if they must be alive.
func check_win(_context: WinContext) -> StringName:
	return Winners.NONE


## Override to [method listen] to [EventBus]. Handlers run even while poisoned or dead, so check
## [method GameManager.is_working] in them if that matters.
func connect_signals() -> void:
	pass


## Connects [param handler] until [method stop_listening]. Use this instead of connecting directly.
func listen(sig: Signal, handler: Callable) -> void:
	sig.connect(handler)
	_connections.append(Connection.new(sig, handler))


## Ends the ability: when the game resets, or the player becomes another role.
func stop_listening() -> void:
	for c in _connections:
		if c.sig.is_connected(c.handler):
			c.sig.disconnect(c.handler)

	_connections.clear()
