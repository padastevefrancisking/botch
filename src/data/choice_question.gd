class_name ChoiceQuestion
extends Question

## Pick one of these players or roles. Asked by [method GameManager.choose]. The first is the
## default. An answer is the id of an option.

## Players or roles.
var options: Array
## A [ChoiceReasons] id.
var reason: StringName
## Who it's about, see [method GameManager.choose].
var context: Dictionary

var picked: Variant


func _init(p_options: Array, p_reason: StringName, p_context: Dictionary) -> void:
	self.options = p_options
	self.reason = p_reason
	self.context = p_context
	self.picked = p_options[0]


func to_view() -> Dictionary:
	var view := {
		"reason": self.reason,
		"options": self.options.map(func(o: Variant) -> StringName: return o.id),
		"default": self.options[0].id,
	}
	view.merge(self.context)
	return view


func take(answer: Variant) -> bool:
	for option: Variant in self.options:
		if Answers.is_text(answer) and option.id == StringName(answer):
			self.picked = option
			return true
	return false
