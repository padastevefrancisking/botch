class_name VoteRound
extends RefCounted

## One nomination and the hands raised for it.

var nominator: PlayerState
var nominee: PlayerState
var hands: Array[PlayerState] = []
## How many votes it got. Set once, by [method Day.close_vote].
var final_count := 0


func _init(p_nominator: PlayerState, p_nominee: PlayerState) -> void:
	self.nominator = p_nominator
	self.nominee = p_nominee
