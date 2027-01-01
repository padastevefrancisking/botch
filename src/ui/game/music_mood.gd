class_name MusicMood
extends AudioStreamPlayer

## The music of one mood, such as the night. Plays its tracks in a random order, with a pause
## between them, until [method end].

@export var tracks: Array[MusicTrack] = []
## How loud this mood is, next to the others.
@export_range(-24.0, 0.0, 0.5, "suffix:dB") var loudness_db := 0.0
## How long it waits before the first track, such as for the sound of who won.
@export_range(0.0, 10.0, 0.1, "suffix:s") var delay := 0.0
@export_range(0.0, 10.0, 0.1, "suffix:s") var fade_in := 2.0
@export_range(0.0, 10.0, 0.1, "suffix:s") var fade_out := 1.5
## The silence between two tracks.
@export_range(0.0, 30.0, 0.5, "suffix:s") var gap := 4.0

## What plays now, or played last.
var track: MusicTrack

## What still comes before any track is played again.
var _queue: Array[MusicTrack] = []
var _is_wanted := false
## The track is almost over, so it fades out.
var _is_closing := false
## From 0 (silent) to 1.
var _fade := 0.0
var _tween: Tween


func _ready() -> void:
	finished.connect(_on_finished)


func _process(_delta: float) -> void:
	if not _is_wanted or _is_closing or not playing:
		return
	if stream.get_length() - get_playback_position() < fade_out:
		_is_closing = true
		_fade_to(0.0, fade_out)


## Goes on where it stopped after [method hold], or else starts with another track. Does nothing if
## it's already on.
func begin() -> void:
	if _is_wanted:
		return
	_is_wanted = true
	if playing or stream_paused:
		stream_paused = false
		_is_closing = false
		_fade_to(1.0, fade_in)
	elif delay > 0.0:
		_play_after(delay)
	else:
		_play_next()


## Fades out, and remembers where it was.
func hold() -> void:
	if not _is_wanted:
		return
	_is_wanted = false
	_fade_to(0.0, fade_out)
	if playing:
		_tween.tween_callback(set_stream_paused.bind(true))


## Fades out for good.
func end() -> void:
	_is_wanted = false
	if stream_paused:
		_stop()
	elif playing:
		_fade_to(0.0, fade_out)
		_tween.tween_callback(_stop)
	elif _tween != null:
		_tween.kill()


func _stop() -> void:
	stop()
	stream_paused = false


func _play_after(seconds: float) -> void:
	_restart_tween()
	_tween.tween_interval(seconds)
	_tween.tween_callback(_play_next)


func _play_next() -> void:
	if _queue.is_empty():
		_queue = tracks.duplicate()
		_queue.shuffle()
		# The last one doesn't come again at once
		if _queue.front() == track:
			_queue.reverse()
	track = _queue.pop_front()
	stream = track.stream
	_is_closing = false
	_set_fade(0.0)
	play()
	_fade_to(1.0, fade_in)


func _on_finished() -> void:
	if _is_wanted:
		_play_after(gap)


func _fade_to(fade: float, seconds: float) -> void:
	_restart_tween()
	_tween.tween_method(_set_fade, _fade, fade, seconds)


func _set_fade(fade: float) -> void:
	_fade = fade
	volume_linear = fade * db_to_linear(track.volume_db + loudness_db)


func _restart_tween() -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
