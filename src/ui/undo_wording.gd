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
	GameAction.START: "your last answer",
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
	if step.is_empty():
		return ""

	if DEEDS.has(step["kind"]):
		return DEEDS[step["kind"]] % Wording.player_name(step["player"], view)
	if OTHERS.has(step["kind"]):
		return OTHERS[step["kind"]]
	if step["kind"] == RequestKinds.GIVE_INFO:
		return "telling %s" % _who_was_told(step, view)

	var awake: StringName = view.awake().get("player", &"")
	if step["kind"] == RequestKinds.WAKE_NEXT and awake != &"":
		return "waking %s" % Wording.player_name(awake, view)
	return _next_phase(step)


static func _who_was_told(step: Dictionary, view: GameView) -> String:
	var id: StringName = view.awake().get("player", &"")
	for entry: Dictionary in step["entries"]:
		if entry["kind"] == LogKinds.TOLD:
			id = entry["data"]["info"]["receiver"]
	return Wording.player_name(id, view)


static func _next_phase(step: Dictionary) -> String:
	var text := "the last step"
	for entry: Dictionary in step["entries"]:
		if entry["kind"] == LogKinds.VOTED:
			return "closing the vote"
		if entry["kind"] == LogKinds.PHASE:
			text = BEGAN.get(entry["data"]["phase"], text)
	return text
