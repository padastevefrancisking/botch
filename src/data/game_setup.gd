class_name GameSetup
extends RefCounted

## The game the Storyteller is putting together: who sits where, and with which role. Everything can
## change until [method GameManager.start_from] uses it.

## Something changed, so the screen should read the counts again.
signal changed

## In seat order. A seat's position in the list is its seat number.
var seats: Array[Seat] = []


func add_seat(seat: Seat) -> void:
	self.seats.append(seat)
	changed.emit()


func remove_seat(seat: Seat) -> void:
	self.seats.erase(seat)
	changed.emit()


## Moves [param seat] to [param position], and everyone in between shifts by one. The player keeps
## their role.
func move_seat(seat: Seat, position: int) -> void:
	self.seats.erase(seat)
	self.seats.insert(clampi(position, 0, self.seats.size()), seat)
	changed.emit()


## Gives [param role] to [param seat], or clears it when null. If someone else has that role, the
## two swap, so no role is ever given out twice (RULE-04).
func assign(seat: Seat, role: RoleDef) -> void:
	for other in self.seats:
		if role != null and other.role != null and other.role.id == role.id:
			other.role = seat.role

	seat.role = role
	changed.emit()


## Deals the roles already given out to random players, as if they had drawn them from a bag.
func shuffle_roles() -> void:
	var dealt: Array[RoleDef] = []
	for seat in self.seats:
		dealt.append(seat.role)
	_deal(dealt)


## Replaces every role with a random game from [param script].
func randomize_roles(script: Array[RoleDef]) -> void:
	var bag := Bag.random(self.seats.size(), script)
	if not bag.is_empty():
		_deal(bag)


## The roles given out so far.
func roles() -> Array[RoleDef]:
	var out: Array[RoleDef] = []
	for seat in self.seats:
		if seat.role != null:
			out.append(seat.role)
	return out


## How many roles of each team this game needs, by [enum Teams.Kind]. Worked out again every time,
## so giving out the Baron, or taking it back, changes it at once.
func needed() -> Dictionary[Teams.Kind, int]:
	return Bag.counts_for(self.seats.size(), roles())


## How many roles of [param team] are given out so far.
func picked(team: Teams.Kind) -> int:
	return roles().filter(func(r: RoleDef) -> bool: return r.team == team).size()


## Whether everyone has a role and the teams add up.
func can_start() -> bool:
	return roles().size() == self.seats.size() and Bag.is_valid(roles())


## Gives one entry of [param dealt] to each seat, in random order. A null entry leaves that seat
## without a role.
func _deal(dealt: Array[RoleDef]) -> void:
	dealt.shuffle()
	for i in self.seats.size():
		self.seats[i].role = dealt[i]
	changed.emit()
