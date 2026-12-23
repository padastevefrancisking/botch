class_name VoteRound
extends RefCounted

## One nomination and the hands raised for it.

var nominee: PlayerState
var hands: Array[PlayerState] = []
