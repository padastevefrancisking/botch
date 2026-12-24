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
## They left the game, which isn't a death (RULE-40).
signal player_departed(player_id: StringName)
## Someone claimed to use a day ability, such as the Slayer's shot. It may be a bluff.
signal day_ability_claimed(player_id: StringName, target_id: StringName)
signal announced(kind: StringName)
## [param winner] is a [Winners] id.
signal game_over(winner: StringName)

## Server side: the full info, as told to its receiver.
signal info_told(info: Info)
## Client side: only what the receiver may see, from [method Info.to_view].
signal info_received(view: Dictionary)
