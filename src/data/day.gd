class_name Day
extends RefCounted

## One day: its nominations, votes and execution. [GameManager] starts a new one each dawn.

## Every nomination made today, in order, including the one being voted on.
var votes: Array[VoteRound] = []
## The nomination being voted on right now, or null.
var current: VoteRound
## Who will be executed when the day ends, or null.
var on_block: PlayerState
## Who was executed today, even if they were already dead, or null.
var executed: PlayerState


## Whether [param nominator] may nominate [param nominee] right now. Dead players can be nominated,
## but can't nominate (RULE-20).
func can_nominate(nominator: PlayerState, nominee: PlayerState) -> bool:
	# Only one execution a day, so nominations end after the Virgin's
	if GameManager.phase != Phases.NOMINATIONS or self.executed != null:
		return false
	if not nominator.is_in_play() or nominee.departed:
		return false

	# Once a day each: make a nomination, and be nominated (RULE-21)
	return not self.votes.any(
		func(v: VoteRound) -> bool: return v.nominator == nominator or v.nominee == nominee
	)


func nominate(nominator: PlayerState, nominee: PlayerState) -> void:
	if not can_nominate(nominator, nominee):
		return

	# Record it first, so it counts even if the Virgin stops the vote
	var vote_round := VoteRound.new(nominator, nominee)
	self.votes.append(vote_round)
	EventBus.player_nominated.emit(nominee.id, nominator.id)

	# The Virgin may have just executed the nominator, so there's nothing left to vote on
	if self.executed == null:
		self.current = vote_round
		GameManager.set_phase(Phases.VOTING)


## Whether [param voter] may have their hand up right now.
func can_vote(voter: PlayerState) -> bool:
	return self.current != null and _ask_vote(voter).allowed


func raise_hand(voter: PlayerState) -> void:
	if can_vote(voter) and not self.current.hands.has(voter):
		self.current.hands.append(voter)


func lower_hand(voter: PlayerState) -> void:
	if self.current != null:
		self.current.hands.erase(voter)


## Ends the vote: counts the hands, spends the last vote of each dead voter, and updates who is on
## the block.
func close_vote() -> void:
	# Not during a vote, or the game ended in the middle of one
	if GameManager.phase != Phases.VOTING:
		return

	var best := _best_count()
	var count := _count_hands()
	self.current.final_count = count

	# A tie clears the block, and the next nomination must still beat that count (RULE-25)
	if Voting.is_on_block(count, _living(), best):
		self.on_block = self.current.nominee
	elif count == best:
		self.on_block = null

	EventBus.vote_closed.emit(
		self.current.nominee.id, PlayerState.ids(self.current.hands), self.current.final_count
	)
	self.current = null
	GameManager.set_phase(Phases.NOMINATIONS)


## Ends the day: executes whoever is on the block, then checks for wins that need the day to be
## over, such as the Mayor's. Close the vote first.
func end() -> void:
	if not Phases.is_day(GameManager.phase) or self.current != null:
		return

	# Nobody else is executed if the Virgin already caused today's execution
	if _has_execution():
		GameManager.set_phase(Phases.EXECUTION)
		GameManager.execute(self.on_block)

	GameManager.check_win(DayEndContext.new(self.executed != null))


## Whether someone is still waiting to be executed. They may have left since the vote.
func _has_execution() -> bool:
	return self.on_block != null and not self.on_block.departed and self.executed == null


## Counts the hands that are up and spends the last vote of each dead voter.
func _count_hands() -> int:
	var total := 0
	for voter: PlayerState in self.current.hands.duplicate():
		# Ask again: they may have left since raising their hand
		var vote := _ask_vote(voter)
		if not vote.allowed:
			lower_hand(voter)
			continue

		total += vote.weight
		if not voter.alive:
			voter.has_ghost_vote = false
	return total


## The highest count of today's closed votes.
func _best_count() -> int:
	var best := 0
	for v in self.votes:
		best = maxi(best, v.final_count)
	return best


func _living() -> int:
	return GameManager.players.filter(func(p: PlayerState) -> bool: return p.is_in_play()).size()


func _ask_vote(voter: PlayerState) -> VoteQuery:
	return GameManager.ask(VoteQuery.new(voter, self.current)) as VoteQuery
