class_name EmpathAbility
extends Ability


func gives_info() -> bool:
	return true


func act(_target: Array[PlayerState]) -> void:
	var evil := AlignmentReveal.new(true)

	var ring := GameManager.players.filter(func(p: PlayerState) -> bool: return p.is_in_play())
	var neighbours := Seating.living_neighbours(ring, self.me)

	var form := CountForm.new(self.me, evil, neighbours)
	GameManager.tell(form)
