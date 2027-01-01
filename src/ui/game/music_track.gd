class_name MusicTrack
extends Resource

## One piece of music, and what it takes to sound as loud as the others.

@export var stream: AudioStream
## Files differ a lot in how loud they are. This brings each one to the same level (PLAY-23), which
## is -21 LUFS, a measure of how loud people hear something.
@export_range(-24.0, 6.0, 0.1, "suffix:dB") var volume_db := 0.0
