class_name GameLog
extends Node

## Writes down what happens in the game, by listening to [EventBus]. Players see the public entries
## during the game, and everything once every role is revealed (ST-10).

signal added(entry: LogEntry)

## Everything so far, in order. Only for the Storyteller until every role is revealed.
var entries: Array[LogEntry] = []


func _ready() -> void:
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.player_nominated.connect(_on_player_nominated)
	EventBus.vote_closed.connect(_on_vote_closed)
	EventBus.vote_cancelled.connect(_on_vote_cancelled)
	EventBus.player_executed.connect(_on_player_executed)
	EventBus.player_died.connect(_on_player_died)
	EventBus.night_deaths_announced.connect(_on_night_deaths_announced)
	EventBus.day_ability_claimed.connect(_on_day_ability_claimed)
	EventBus.player_departed.connect(_on_player_departed)
	EventBus.announced.connect(_on_announced)
	EventBus.winner_declared.connect(_on_winner_declared)
	EventBus.game_over.connect(_on_game_over)
	EventBus.role_revealed.connect(_on_role_revealed)

	EventBus.player_picked.connect(_on_player_picked)
	EventBus.attack_blocked.connect(_on_attack_blocked)
	EventBus.storyteller_chose.connect(_on_storyteller_chose)
	EventBus.info_told.connect(_on_info_told)
	EventBus.step_undone.connect(_on_step_undone)


## What the players may see right now.
func for_players() -> Array[LogEntry]:
	if GameManager.is_all_revealed():
		return self.entries
	return self.entries.filter(func(e: LogEntry) -> bool: return e.is_public)


func clear() -> void:
	# A new list, so whoever kept the last game's log still has it
	self.entries = []


func _add(kind: StringName, data: Dictionary, is_public := true) -> void:
	var entry := LogEntry.new(kind, data, is_public)
	self.entries.append(entry)
	added.emit(entry)


func _add_secret(kind: StringName, data: Dictionary) -> void:
	_add(kind, data, false)


func _on_phase_changed(phase: StringName) -> void:
	# The end of the game has its own entry
	if phase == Phases.GAME_OVER:
		return

	_add(LogKinds.PHASE, {"phase": phase, "night": GameManager.night_number})

	# The Storyteller's choices are made by now, such as who the Drunk thinks they are
	if phase == Phases.FIRST_NIGHT:
		var pages := GameManager.players.map(
			func(p: PlayerState) -> Dictionary: return GrimoireEntry.new(p).to_view()
		)
		_add_secret(LogKinds.GRIMOIRE, {"entries": pages})


func _on_player_nominated(p_id: StringName, n_id: StringName) -> void:
	_add(LogKinds.NOMINATED, {"player": p_id, "nominator": n_id})


func _on_vote_closed(
	p_id: StringName, voters: Array[StringName], count: int, saved_id: StringName
) -> void:
	var data := {"player": p_id, "voters": voters, "count": count}
	if saved_id != &"":
		data["tied_with"] = saved_id
	_add(LogKinds.VOTED, data)


func _on_vote_cancelled(p_id: StringName) -> void:
	_add(LogKinds.VOTE_CANCELLED, {"player": p_id})


func _on_player_executed(p_id: StringName) -> void:
	_add(LogKinds.EXECUTED, {"player": p_id})


func _on_player_died(p_id: StringName, cause: StringName) -> void:
	# Players hear about night deaths at dawn, and never how they happened (RULE-12)
	_add(LogKinds.DIED, {"player": p_id, "cause": cause}, Phases.is_day(GameManager.phase))


func _on_night_deaths_announced(ids: Array[StringName]) -> void:
	_add(LogKinds.NIGHT_DEATHS, {"players": ids})


func _on_day_ability_claimed(p_id: StringName, t_id: StringName) -> void:
	_add(LogKinds.CLAIMED, {"player": p_id, "target": t_id})


func _on_player_departed(p_id: StringName) -> void:
	_add(LogKinds.DEPARTED, {"player": p_id})


func _on_announced(kind: StringName) -> void:
	_add(LogKinds.ANNOUNCED, {"announcement": kind})


func _on_winner_declared(winner: StringName) -> void:
	_add(LogKinds.WINNER_DECLARED, {"winner": winner})


func _on_game_over(winner: StringName) -> void:
	_add(LogKinds.GAME_OVER, {"winner": winner})


func _on_role_revealed(p_id: StringName, role_id: StringName) -> void:
	_add(LogKinds.REVEALED, {"player": p_id, "role": role_id})


func _on_player_picked(p_id: StringName, targets: Array[StringName]) -> void:
	_add_secret(LogKinds.PICKED, {"player": p_id, "targets": targets})


func _on_attack_blocked(p_id: StringName) -> void:
	_add_secret(LogKinds.ATTACK_BLOCKED, {"player": p_id})


func _on_storyteller_chose(reason: StringName, choice: StringName) -> void:
	_add_secret(LogKinds.CHOSEN, {"reason": reason, "choice": choice})


func _on_info_told(info: Info) -> void:
	_add_secret(LogKinds.TOLD, {"info": info.to_view()})


func _on_step_undone(
	kind: StringName, p_id: StringName, undone: Array[Dictionary], is_public: bool
) -> void:
	if is_public:
		_add(LogKinds.WENT_BACK, {})
	_add_secret(LogKinds.UNDONE, {"kind": kind, "player": p_id, "entries": undone})
