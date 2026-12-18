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
const GAME_OVER := &"PHASE_GAMEOVER"
