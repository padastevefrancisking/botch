extends Node

## Signals for what happens in the game. Listeners such as abilities and the UI connect here, so
## they don't depend on whoever sends them.

@warning_ignore_start("unused_signal")
signal phase_changed(phase: StringName)
## The phase's timer ran out. The phase doesn't change until the Storyteller moves on (RULE-13).
signal time_up
## Sent the moment they die, even at night, so abilities can react. Players only hear about night
## deaths from [signal night_deaths_announced]. [param cause] is a [DeathCauses] id.
signal player_died(player_id: StringName, cause: StringName)
## Sent at dawn with everyone who died that night, without saying how (RULE-12). May be empty.
signal night_deaths_announced(player_ids: Array[StringName])
signal player_executed(player_id: StringName)
signal player_nominated(player_id: StringName, nominator_id: StringName)
## [param voter_ids] are the hands that counted (RULE-27). [param saved_id] is who was about to be
## executed until this tie (RULE-25), or empty.
signal vote_closed(
	player_id: StringName, voter_ids: Array[StringName], count: int, saved_id: StringName
)
## The vote about them was closed but doesn't count, because they left during it (RULE-40).
signal vote_cancelled(player_id: StringName)
## They left the game, which isn't a death (RULE-40).
signal player_departed(player_id: StringName)
## Someone claimed to use a day ability, such as the Slayer's shot. It may be a bluff.
signal day_ability_claimed(player_id: StringName, target_id: StringName)
signal announced(kind: StringName)
## The Storyteller ended the game early (RULE-41). Sent just before [signal game_over].
signal winner_declared(winner: StringName)
## [param winner] is a [Winners] id.
signal game_over(winner: StringName)
## The Storyteller showed everyone who they really were, after the game (ST-15).
signal role_revealed(player_id: StringName, role_id: StringName)

## Server side: someone picked players at night. Sent even if they're poisoned.
signal player_picked(player_id: StringName, target_ids: Array[StringName])
## Server side: the Demon attacked them, but they're protected or can't be killed.
signal attack_blocked(player_id: StringName)
## Server side: the Storyteller answered [method GameManager.choose]. [param choice_id] is a player
## or a role.
signal storyteller_chose(reason: StringName, choice_id: StringName)
## Server side: the Storyteller took back a step. [param kind] is a [RequestKinds] id,
## [param player_id] is whose it was, and [param entries] is what it had written in the log.
signal step_undone(
	kind: StringName, player_id: StringName, entries: Array[Dictionary], is_public: bool
)
## Server side: the full info, as told to its receiver.
signal info_told(info: Info)
## Client side: we were just told something, from [method Info.to_view].
signal info_received(view: Dictionary)
