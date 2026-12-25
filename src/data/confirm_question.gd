class_name ConfirmQuestion
extends Question

## May this happen? Asked by [History] when an action raised no other question, and when it would
## end the game (ST-12). The only answer is to agree, otherwise the Storyteller sends it back.

## Who would win, or [constant Winners.NONE] if the game goes on.
var winner: StringName


func _init(p_winner: StringName) -> void:
	self.winner = p_winner


func to_view() -> Dictionary:
	return {"winner": self.winner}


func take(_answer: Variant) -> bool:
	return false
