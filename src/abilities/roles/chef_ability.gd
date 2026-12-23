class_name ChefAbility
extends Ability

## The Chef learns how many pairs of evil players sit next to each other. First night only.


func gives_info() -> bool:
	return true


func act(_target: Array[PlayerState]) -> void:
	var form := PairForm.new(self.me, AlignmentReveal.new(true))
	GameManager.tell(form)
