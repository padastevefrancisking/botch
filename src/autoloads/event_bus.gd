extends Node

@warning_ignore_start("unused_signal")
signal phase_changed(phase: StringName)
signal player_died(player_id: StringName, cause: StringName)
signal player_executed(player_id: StringName)
signal announced(kind: StringName)
signal game_over(winner: StringName)

signal info_told(info: Info)
signal info_received(view: Dictionary)
