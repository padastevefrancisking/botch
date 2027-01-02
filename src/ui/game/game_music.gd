class_name GameMusic
extends Node

## Plays the music of each phase (PLAY-20). It only follows what everyone knows, the phase and who
## won, so it never gives away a secret (PLAY-22).

@export var night: MusicMood
@export var talks: MusicMood
## The discussion and the nominations.
@export var debate: MusicMood
@export var good: MusicMood
@export var evil: MusicMood


func moods() -> Array[MusicMood]:
	return [night, talks, debate, good, evil]


## Ends the music, when a new game begins or we leave.
func clear() -> void:
	for mood in moods():
		mood.end()


func update(view: GameView) -> void:
	var phase := view.phase()
	# When we return, the game isn't here yet
	if phase == Phases.SETUP:
		return
	if phase == Phases.VOTING:
		debate.hold()
		return

	var wanted := _mood_of(phase, view.winner())
	for mood in moods():
		if mood != wanted:
			mood.end()
	if wanted != null:
		wanted.begin()


## Null for silence.
func _mood_of(phase: StringName, winner: StringName) -> MusicMood:
	match winner:
		Winners.GOOD:
			return good
		Winners.EVIL:
			return evil
	match phase:
		Phases.FIRST_NIGHT, Phases.NIGHT:
			return night
		Phases.TALKS:
			return talks
		Phases.DISCUSSION, Phases.NOMINATIONS:
			return debate
	return null
