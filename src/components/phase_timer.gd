class_name PhaseTimer
extends Timer

## Counts down the current phase. Running out only tells everyone time is up: the Storyteller still
## decides when to move on (RULE-13).

## Someone changed the time left. Not sent as it counts down.
signal changed

## How long each phase lasts, in seconds. The Storyteller may change these. A phase that isn't
## listed has no timer.
var durations: Dictionary[StringName, float] = Phases.DEFAULT_SECONDS.duplicate()

## While true, a new phase doesn't touch the countdown. For [History], which goes through old phases
## again in an instant.
var is_held := false


func _ready() -> void:
	self.one_shot = true
	self.timeout.connect(func() -> void: EventBus.time_up.emit())
	EventBus.phase_changed.connect(_on_phase_changed)


## Whether the current phase has a timer.
func has_timer() -> bool:
	return self.durations.has(GameManager.phase)


## Starts the countdown for [param phase] from the top, even if it was paused.
func restart(phase: StringName) -> void:
	self.paused = false
	stop()

	if self.durations.has(phase):
		start(self.durations[phase])
	changed.emit()


## Adds [param seconds] to what's left, or takes them away if it's negative. Also adds time after it
## ran out. Taking time away leaves a few seconds, so that nobody is surprised.
func change(seconds: float) -> void:
	var least := minf(self.time_left, Phases.MIN_SECONDS)
	start(clampf(self.time_left + seconds, least, Phases.MAX_SECONDS))
	changed.emit()


func pause(is_paused: bool) -> void:
	self.paused = is_paused
	changed.emit()


## Goes back to how it was in [param view], from [method to_view]. If time had run out, it stays
## that way, without telling everyone again.
func restore(view: Dictionary) -> void:
	stop()
	if view["time_left"] > 0:
		start(view["time_left"])
	self.paused = view["is_paused"]
	changed.emit()


func to_view() -> Dictionary:
	return {
		"has_timer": has_timer(),
		"time_left": self.time_left,
		"is_paused": self.paused,
	}


func _on_phase_changed(phase: StringName) -> void:
	if not self.is_held:
		restart(phase)
