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
	return nominators().has(nominator) and nominees().has(nominee)


## Everyone who may nominate right now. Once a day each (RULE-21).
func nominators() -> Array[PlayerState]:
	if not _is_open():
		return []
	return GameManager.players.filter(
		func(p: PlayerState) -> bool:
			return (
				p.is_in_play()
				and self.votes.all(func(v: VoteRound) -> bool: return v.nominator != p)
			)
	)


## Everyone who may be nominated right now, dead or alive. Once a day each (RULE-21).
func nominees() -> Array[PlayerState]:
	if not _is_open():
		return []
	return GameManager.players.filter(
		func(p: PlayerState) -> bool:
			return (
				not p.departed and self.votes.all(func(v: VoteRound) -> bool: return v.nominee != p)
			)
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


## Hands stay in seat order, so playing the game again can't change it.
func raise_hand(voter: PlayerState) -> void:
	if can_vote(voter) and not self.current.hands.has(voter):
		self.current.hands.append(voter)
		self.current.hands.sort_custom(
			func(a: PlayerState, b: PlayerState) -> bool: return a.seat_no < b.seat_no
		)


func lower_hand(voter: PlayerState) -> void:
	if self.current != null:
		self.current.hands.erase(voter)


## Ends the vote: counts the hands, spends the last vote of each dead voter, and updates who is on
## the block. If the nominee has left, the vote doesn't count and nothing changes (RULE-40).
func close_vote() -> void:
	# Not during a vote, or the game ended in the middle of one
	if GameManager.phase != Phases.VOTING:
		return

	if self.current.nominee.departed:
		EventBus.vote_cancelled.emit(self.current.nominee.id)
	else:
		_count_vote()
	self.current = null
	GameManager.set_phase(Phases.NOMINATIONS)


func _count_vote() -> void:
	var best := _best_count()
	var count := _count_hands()
	self.current.final_count = count

	# A tie clears the block, and the next nomination must still beat that count (RULE-25)
	var saved: StringName
	if Voting.is_on_block(count, _living(), best):
		self.on_block = self.current.nominee
	elif count == best:
		saved = self.on_block.id if has_execution() else &""
		self.on_block = null

	EventBus.vote_closed.emit(
		self.current.nominee.id, PlayerState.ids(self.current.hands), count, saved
	)


## Ends the day: executes whoever is on the block, then checks for wins that need the day to be
## over, such as the Mayor's. Close the vote first.
func end() -> void:
	if not Phases.is_day(GameManager.phase) or self.current != null:
		return

	# Nobody else is executed if the Virgin already caused today's execution
	if has_execution():
		GameManager.set_phase(Phases.EXECUTION)
		GameManager.execute(self.on_block)

	GameManager.check_win(DayEndContext.new(self.executed != null))


## Whether someone is still waiting to be executed. They may have left since the vote.
func has_execution() -> bool:
	return self.on_block != null and not self.on_block.departed and self.executed == null


## What everyone may know about the day: who may still nominate and be nominated, the "needed" votes
## to be executed, and who "will_be_executed" if nothing changes, or empty.
func to_view() -> Dictionary:
	return {
		"nominators": PlayerState.ids(nominators()),
		"nominees": PlayerState.ids(nominees()),
		"needed": Voting.to_beat(_living(), _best_count()),
		"will_be_executed": self.on_block.id if has_execution() else &"",
	}


## Only one execution a day, so nominations end after the Virgin's.
func _is_open() -> bool:
	return GameManager.phase == Phases.NOMINATIONS and self.executed == null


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
