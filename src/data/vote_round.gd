class_name VoteRound
extends RefCounted

var nominee: PlayerState
var hands: Array[PlayerState] = []
var bounds: Dictionary[StringName, StringName] = {}
