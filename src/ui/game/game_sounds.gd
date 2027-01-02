class_name GameSounds
extends Node

## Calls us to the screen (PLAY-19), and plays the big moments of the game (PLAY-21). At night, only
## for whoever it's about, so a sound never tells anyone that someone else is awake (RULE-12).

@export var awake: AudioStreamPlayer
## A vote begins.
@export var nomination: AudioStreamPlayer
## A tie saved whoever was on the block.
@export var tie: AudioStreamPlayer
@export var time_up: AudioStreamPlayer
@export var announcement: AudioStreamPlayer
@export var dawn: AudioStreamPlayer
@export var dusk: AudioStreamPlayer
@export var execution: AudioStreamPlayer
@export var good_wins: AudioStreamPlayer
@export var evil_wins: AudioStreamPlayer

var _view: GameView
# What we knew before
var _phase := Phases.SETUP
var _was_awake := false
var _had_time := false
var _heard := 0
var _ties := 0
var _executions := 0
## What arrives now may be old, so it's quiet.
var _is_quiet := true


func _process(_delta: float) -> void:
	if _view != null:
		_follow_time()


## Forgets the game, when a new one begins or we leave. Nothing from before makes a sound, and
## what still plays stops.
func clear() -> void:
	_view = null
	_phase = Phases.SETUP
	_was_awake = false
	_had_time = false
	_heard = 0
	_ties = 0
	_executions = 0
	_is_quiet = true
	for sound: AudioStreamPlayer in get_children():
		sound.stop()


func update(view: GameView, my_id: StringName) -> void:
	_view = view
	var phase := view.phase()
	var is_awake: bool = view.awake().get("player", &"") == my_id and my_id != &""
	# The message that completes the log is still about what we missed
	_is_quiet = _is_quiet or view.is_catching_up
	if is_awake and not _was_awake:
		_play(awake)
	_follow_phase(phase)
	_was_awake = is_awake
	_phase = phase
	_follow_time()
	_follow_announcements(is_awake)
	_follow_ties()
	_follow_executions()
	_is_quiet = view.is_catching_up


## Also quiet while the connection is lost, when nothing calls [method update].
func _play(sound: AudioStreamPlayer) -> void:
	if not _is_quiet and not _view.is_catching_up:
		sound.play()


## Only as the game moves on, so an undo that goes back to dawn or dusk is quiet.
func _follow_phase(phase: StringName) -> void:
	if phase == _phase:
		return
	match phase:
		Phases.VOTING:
			if _phase == Phases.NOMINATIONS:
				_play(nomination)
		Phases.DAWN:
			if Phases.is_night(_phase):
				_play(dawn)
		Phases.DUSK:
			if Phases.is_day(_phase):
				_play(dusk)
		Phases.GAME_OVER:
			if _phase != Phases.SETUP:
				_play(good_wins if _view.winner() == Winners.GOOD else evil_wins)


## Not after an undo goes back to when time was already up, because everyone has heard that.
func _follow_time() -> void:
	if _had_time and _view.has_run_out():
		_play(time_up)
	_had_time = _view.has_timer() and _view.time_left() > 0


## A new one is the last thing in the log.
func _follow_announcements(is_awake: bool) -> void:
	var entries := _view.log_entries
	var said := entries.filter(func(e: LogEntry) -> bool: return e.kind == LogKinds.ANNOUNCED)
	var is_new: bool = said.size() > _heard and entries.back().kind == LogKinds.ANNOUNCED
	if is_new and (is_awake or not Phases.is_night(_phase)):
		_play(announcement)
	_heard = said.size()


func _follow_ties() -> void:
	var is_tie := func(e: LogEntry) -> bool:
		return e.kind == LogKinds.VOTED and e.data.has("tied_with")
	var ties := _view.log_entries.filter(is_tie).size()
	if ties > _ties:
		_play(tie)
	_ties = ties


## Also the one the Virgin causes. If it ends the game, we only hear who won.
func _follow_executions() -> void:
	var is_execution := func(e: LogEntry) -> bool: return e.kind == LogKinds.EXECUTED
	var executions := _view.log_entries.filter(is_execution).size()
	if executions > _executions and _phase != Phases.GAME_OVER:
		_play(execution)
	_executions = executions
