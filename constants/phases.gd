class_name Phases

## The parts of a game, held in [member GameManager.phase] and sent with
## [signal EventBus.phase_changed].

const SETUP := &"PHASE_SETUP"
const FIRST_NIGHT := &"PHASE_FIRST_NIGHT"
const NIGHT := &"PHASE_NIGHT"
const DAWN := &"PHASE_DAWN"
const TALKS := &"PHASE_TALKS"
const DISCUSSION := &"PHASE_DISCUSSION"
const NOMINATIONS := &"PHASE_NOMINATIONS"
const VOTING := &"PHASE_VOTING"
const EXECUTION := &"PHASE_EXECUTION"
## Players walk home (RULE-16).
const DUSK := &"PHASE_DUSK"
const GAME_OVER := &"PHASE_GAMEOVER"

## How long each phase lasts unless the Storyteller changes it. Used by [PhaseTimer]. The others
## have no timer: nights take as long as they take, and the phases in between are short (RULE-13).
const DEFAULT_SECONDS: Dictionary[StringName, float] = {
	TALKS: 300.0,
	DISCUSSION: 180.0,
	NOMINATIONS: 60.0,
	VOTING: 30.0,
}
## The shortest and longest the Storyteller may make a phase (ST-02).
const MIN_SECONDS := 5.0
const MAX_SECONDS := 3600.0


## Dusk is neither day nor night: nominations and claims are over, but nobody sleeps yet.
static func is_day(phase_id: StringName) -> bool:
	var day: Array[StringName] = [DAWN, TALKS, DISCUSSION, NOMINATIONS, VOTING, EXECUTION]
	return phase_id in day


static func is_night(phase_id: StringName) -> bool:
	var night: Array[StringName] = [FIRST_NIGHT, NIGHT]
	return phase_id in night
