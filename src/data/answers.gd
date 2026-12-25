class_name Answers
extends RefCounted

## The Storyteller's answers for one [GameAction], handed out in the order the questions come up.
## The game can't stop halfway through a rule, so a question without an answer gets the default and
## is kept in [member open]. [History] then undoes everything and asks it.

## The first question without an answer, from [method Question.to_view]. Empty if there is none.
var open := {}
## Whether one of the answers wasn't allowed.
var has_bad_answer := false
## Whether anything was asked at all.
var was_asked := false

var _left: Array


func _init(answers: Array) -> void:
	_left = answers.duplicate()


func give_to(question: Question) -> void:
	self.was_asked = true
	if _left.is_empty():
		if self.open.is_empty():
			self.open = question.to_view()
		return

	# Null means the Storyteller agreed with the default
	var answer: Variant = _left.pop_front()
	if answer != null and not question.take(answer):
		self.has_bad_answer = true


# For questions and forms that read an answer. It can be anything


static func is_text(value: Variant) -> bool:
	return value is String or value is StringName


## The player with the id under [param key], or null.
static func player(answer: Dictionary, key: String) -> PlayerState:
	var id: Variant = answer.get(key)
	return GameManager.player_by_id(StringName(id)) if is_text(id) else null


## The one of [param reveals] with the id under [param key], or null.
static func reveal(answer: Dictionary, key: String, reveals: Array[Reveal]) -> Reveal:
	var id: Variant = answer.get(key)
	for r in reveals:
		if is_text(id) and r.id() == StringName(id):
			return r
	return null
