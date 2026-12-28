class_name InfoQuestion
extends Question

## Is this what they should learn? Asked by [method GameManager.tell], even if there is nothing to
## change, so that a wait doesn't mean that they're poisoned or the Drunk (ST-11). The form says
## what an answer looks like.

var form: InfoForm


func _init(p_form: InfoForm) -> void:
	self.form = p_form


func to_view() -> Dictionary:
	return {
		"kind": self.form.kind(),
		"info": self.form.to_info().to_view(),
		"may_be_false": self.form.may_be_false(),
		"options": self.form.options_view(),
	}


func take(answer: Variant) -> bool:
	if self.form.take(answer) and self.form.is_valid():
		return true

	self.form.pick_default()
	return false
