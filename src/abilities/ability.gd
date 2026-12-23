class_name Ability
extends Resource


class Connection:
	var sig: Signal
	var handler: Callable

	func _init(p_sig: Signal, p_handler: Callable) -> void:
		self.sig = p_sig
		self.handler = p_handler


var me: PlayerState
var _connections: Array[Connection] = []


##How many players this ability picks at night.
func target_count() -> int:
	return 0


##Whether [param _target] is a legal pick tonight.
func can_target(_target: PlayerState) -> bool:
	return true


## How many Outsiders this role adds at setup, each replacing a Townsfolk. Asked before the game
## starts, so [member me] is still null.
func extra_outsiders() -> int:
	return 0


## True for abilities that only learn things. A hexed info ability still acts,
## but what it learns may be false. Any other hexed ability fails.
func gives_info() -> bool:
	return false


func may_learn_false() -> bool:
	return false


## True if the ability keeps working after death.
func works_when_dead() -> bool:
	return false


func act(_target: Array[PlayerState]) -> void:
	pass


func modify(_query: Query) -> void:
	pass


## Which side wins because of this ability, a [Winners] id. [WinCheck] doesn't call it while the
## owner is poisoned, but does when they're dead, so check [member me] if they must be alive.
func check_win(_context: WinContext) -> StringName:
	return Winners.NONE


func connect_signals() -> void:
	pass


func listen(sig: Signal, handler: Callable) -> void:
	sig.connect(handler)
	_connections.append(Connection.new(sig, handler))


func stop_listening() -> void:
	for c in _connections:
		if c.sig.is_connected(c.handler):
			c.sig.disconnect(c.handler)

	_connections.clear()
