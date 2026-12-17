class_name VoteQuery
extends Query

var voter: PlayerState
var vote_round: VoteRound
var weight := 1
var allowed: bool


func _init(p_voter: PlayerState, p_round: VoteRound) -> void:
	self.voter = p_voter
	self.vote_round = p_round
	self.allowed = not self.voter.departed and (self.voter.alive or self.voter.has_ghost_vote)
