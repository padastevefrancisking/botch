class_name PhaseTimer
extends Timer

## Counts down the current phase. Running out only tells everyone time is up: the Storyteller still
## decides when to move on (RULE-13). Pause it with [member Timer.paused].

## How long each phase lasts, in seconds. The Storyteller may change these. A phase that isn't
## listed has no timer.
var durations: Dictionary[StringName, float] = Phases.DEFAULT_SECONDS.duplicate()


func _ready() -> void:
	self.one_shot = true
	self.timeout.connect(func() -> void: EventBus.time_up.emit())
	EventBus.phase_changed.connect(restart)


## Starts the countdown for [param phase] from the top, even if it was paused.
func restart(phase: StringName) -> void:
	self.paused = false
	stop()

	if self.durations.has(phase):
		start(self.durations[phase])


## Adds [param seconds] to what's left. Also works after time ran out.
func extend(seconds: float) -> void:
	start(self.time_left + seconds)
