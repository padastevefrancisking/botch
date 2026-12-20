class_name ChefAbility
extends Ability


func gives_info() -> bool:
	return true


func act(_target: Array[PlayerState]) -> void:
	var form := PairForm.new(self.me, AlignmentReveal.new(true))
	GameManager.tell(form)
