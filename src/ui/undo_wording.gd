class_name UndoWording
extends RefCounted

## Names the step that the Storyteller's undo would take back (ST-13), such as "Ana's nomination".

## Something a player did, or the Storyteller for them.
const DEEDS: Dictionary[StringName, String] = {
	RequestKinds.PICK: "%s's choice",
	RequestKinds.NOMINATE: "%s's nomination",
	RequestKinds.CLAIM: "%s's claim",
}
const OTHERS: Dictionary[StringName, String] = {
	RequestKinds.DECLARE_WINNER: "ending the game",
	GameAction.START: "the last answer",
	GameAction.WHOLE_START: "all the choices before the first night",
}
## By the phase that the step began.
const BEGAN: Dictionary[StringName, String] = {
	Phases.NIGHT: "starting the night",
	Phases.DAWN: "ending the night",
	Phases.TALKS: "starting the talks",
	Phases.DISCUSSION: "starting the discussion",
	Phases.NOMINATIONS: "opening nominations",
	Phases.EXECUTION: "the execution",
	Phases.DUSK: "going to dusk",
}


## [param step] is [method GameView.undo]. Empty if there is nothing to take back.
static func of(step: Dictionary, view: GameView) -> String:
	return "" if step.is_empty() else _name(step, view, view.awake().get("player", &""))


## The same for a step that was taken back before, from the log. We no longer know who was awake.
static func of_past(step: Dictionary, view: GameView) -> String:
	return _name(step, view, &"")


static func _name(step: Dictionary, view: GameView, awake: StringName) -> String:
	if DEEDS.has(step["kind"]):
		return DEEDS[step["kind"]] % Wording.player_name(step["player"], view)
	if OTHERS.has(step["kind"]):
		return OTHERS[step["kind"]]
	if step["kind"] == RequestKinds.GIVE_INFO:
		return "telling %s" % _who_was_told(step, view, awake)

	if step["kind"] == RequestKinds.WAKE_NEXT and awake != &"":
		return "waking %s" % Wording.player_name(awake, view)
	return _next_phase(step)


static func _who_was_told(step: Dictionary, view: GameView, awake: StringName) -> String:
	var id := awake
	for entry: Dictionary in step["entries"]:
		if entry["kind"] == LogKinds.TOLD:
			id = entry["data"]["info"]["receiver"]
	return Wording.player_name(id, view)


static func _next_phase(step: Dictionary) -> String:
	var text := "the last step"
	for entry: Dictionary in step["entries"]:
		if entry["kind"] in [LogKinds.VOTED, LogKinds.VOTE_CANCELLED]:
			return "closing the vote"
		if entry["kind"] == LogKinds.PHASE:
			text = BEGAN.get(entry["data"]["phase"], text)
	return text
