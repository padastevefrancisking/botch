class_name LogKinds
extends RefCounted

## What a [LogEntry] is about. Each one lists what its [member LogEntry.data] holds. Players and
## roles are always ids. If the Storyteller nominated, claimed or picked for someone,
## [code]is_by_storyteller[/code] is true.

## The game moved on. [code]phase[/code], [code]night[/code] (day 1 comes after night 1).
const PHASE := &"LOG_PHASE"
## [code]player[/code], [code]nominator[/code].
const NOMINATED := &"LOG_NOMINATED"
## [code]player[/code], [code]voters[/code], [code]count[/code]. Only if a tie cleared the block:
## [code]tied_with[/code], who was on it.
const VOTED := &"LOG_VOTED"
## [code]player[/code], who left during the vote about them. It doesn't count.
const VOTE_CANCELLED := &"LOG_VOTE_CANCELLED"
## [code]player[/code]. They may have been dead already.
const EXECUTED := &"LOG_EXECUTED"
## [code]player[/code], [code]cause[/code]. Secret at night.
const DIED := &"LOG_DIED"
## What everyone hears at dawn. [code]players[/code], which may be empty.
const NIGHT_DEATHS := &"LOG_NIGHT_DEATHS"
## [code]player[/code], [code]target[/code]. Someone claimed a day ability.
const CLAIMED := &"LOG_CLAIMED"
## [code]player[/code].
const DEPARTED := &"LOG_DEPARTED"
## [code]announcement[/code].
const ANNOUNCED := &"LOG_ANNOUNCED"
## The Storyteller ended the game early. [code]winner[/code].
const WINNER_DECLARED := &"LOG_WINNER_DECLARED"
## The Storyteller took back a step, without saying which.
const WENT_BACK := &"LOG_WENT_BACK"
## [code]winner[/code].
const GAME_OVER := &"LOG_GAME_OVER"
## [code]player[/code], [code]role[/code]. After the game.
const REVEALED := &"LOG_REVEALED"

## Secret: every role as the game starts. [code]entries[/code], from [GrimoireEntry].
const GRIMOIRE := &"LOG_GRIMOIRE"
## Secret: [code]player[/code], [code]targets[/code]. They may be poisoned, so it had no effect.
const PICKED := &"LOG_PICKED"
## Secret: [code]player[/code]. The Demon's attack failed.
const ATTACK_BLOCKED := &"LOG_ATTACK_BLOCKED"
## Secret: [code]reason[/code], [code]choice[/code]. The Storyteller's pick, a [ChoiceReasons] id.
const CHOSEN := &"LOG_CHOSEN"
## Secret: [code]info[/code], from [method Info.to_view].
const TOLD := &"LOG_TOLD"
## Secret: the step that was taken back. [code]kind[/code], a [RequestKinds] id,
## [code]player[/code], and [code]entries[/code], what the log said about it.
const UNDONE := &"LOG_UNDONE"
