class_name LogWording
extends RefCounted

## Turns the log into sentences (ST-10). Everyone reads what the host sent them, so the Storyteller
## has more lines than the players, until every role is revealed.

## How a line looks: a type of the theme.
const PART := &"Heading"
const PLAIN := &"Label"
## What we did or learned ourselves.
const MINE := &"Notice"
## What only the Storyteller knows during the game.
const SECRET := &"Faint"

## The end of a line about something the Storyteller did for a player (ST-16).
const FOR_THEM := " The Storyteller did it for them."
## What the Storyteller decided, by [ChoiceReasons] id.
const CHOICES: Dictionary[StringName, String] = {
	ChoiceReasons.DRUNK_FAKE_ROLE: "The Drunk thinks they are the %s.",
	ChoiceReasons.RED_HERRING: "%s looks like the Demon to the Fortune Teller.",
	ChoiceReasons.MAYOR_REDIRECT: "The attack on the Mayor hits %s.",
	ChoiceReasons.IMP_STARPASS: "%s becomes the new Imp.",
	ChoiceReasons.RECLUSE_MISREGISTER: "The Recluse looked like the %s.",
	ChoiceReasons.SPY_MISREGISTER: "The Spy looked like the %s.",
}

## Looking like their own role is nothing to write about.
const UNCHANGED: Dictionary[StringName, StringName] = {
	ChoiceReasons.RECLUSE_MISREGISTER: Roles.RECLUSE,
	ChoiceReasons.SPY_MISREGISTER: Roles.SPY,
}


## Every line for [param my_id], as "text" and "look".
static func lines(view: GameView, my_id: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var entries := view.log_entries
	for i in entries.size():
		# Right after it comes the entry that says which step, for those who may read it
		var is_repeated := (
			entries[i].kind == LogKinds.WENT_BACK
			and i + 1 < entries.size()
			and entries[i + 1].kind == LogKinds.UNDONE
		)
		var text := of(entries[i], view, my_id)
		if text != "" and not is_repeated:
			out.append({"text": text, "look": _look(entries[i], my_id)})
	return out


## Empty if it isn't worth a line.
static func of(entry: LogEntry, view: GameView, my_id: StringName) -> String:
	var text := ""
	if entry.is_public:
		text = _public(entry.kind, entry.data, view)
	else:
		text = _secret(entry.kind, entry.data, view, my_id)
	return text + (FOR_THEM if entry.data.get("is_by_storyteller", false) else "")


static func _look(entry: LogEntry, my_id: StringName) -> StringName:
	if entry.kind == LogKinds.PHASE or entry.kind == LogKinds.GAME_OVER:
		return PART
	if _is_mine(entry.kind, entry.data, my_id):
		return MINE
	return PLAIN if entry.is_public else SECRET


static func _is_mine(kind: StringName, data: Dictionary, my_id: StringName) -> bool:
	if kind == LogKinds.TOLD:
		return data["info"]["receiver"] == my_id
	return kind == LogKinds.PICKED and data["player"] == my_id


static func _public(kind: StringName, data: Dictionary, view: GameView) -> String:
	var who := Wording.player_name(data.get("player", &""), view)
	var text := ""
	match kind:
		LogKinds.PHASE:
			text = _part(data)
		LogKinds.NOMINATED:
			text = "%s nominated %s." % [Wording.player_name(data["nominator"], view), who]
		LogKinds.VOTED:
			text = _votes(data, view)
		LogKinds.VOTE_CANCELLED:
			text = DayWording.cancelled_vote(who)
		LogKinds.EXECUTED:
			text = "%s was executed." % who
		LogKinds.DIED:
			# An execution already has its own line
			text = "%s died." % who if data["cause"] == DeathCauses.SLAYER else ""
		LogKinds.NIGHT_DEATHS:
			text = DayWording.night_deaths(data["players"], view)
		LogKinds.CLAIMED:
			var whom := Wording.player_name(data["target"], view)
			text = "%s claimed to be the Slayer and shot %s." % [who, whom]
		LogKinds.DEPARTED:
			text = "%s left the game." % who
		LogKinds.ANNOUNCED:
			text = Messages.announcement(data["announcement"])
		LogKinds.WINNER_DECLARED:
			text = "The Storyteller ended the game."
		LogKinds.WENT_BACK:
			text = "The Storyteller took back the last step."
		LogKinds.GAME_OVER:
			text = "%s wins" % Wording.winner(data["winner"]).capitalize()
		LogKinds.REVEALED:
			text = "%s was the %s." % [who, Wording.role_name(data["role"])]
	return text


static func _secret(
	kind: StringName, data: Dictionary, view: GameView, my_id: StringName
) -> String:
	var who := Wording.player_name(data.get("player", &""), view)
	var text := ""
	match kind:
		LogKinds.GRIMOIRE:
			text = "\n".join(data["entries"].map(Wording.page.bind(view)))
		LogKinds.PICKED:
			var chooser := "You" if _is_mine(kind, data, my_id) else who
			var names: Array = data["targets"].map(Wording.player_name.bind(view))
			text = "%s chose %s." % [chooser, Wording.join(names)]
		LogKinds.DIED:
			text = "%s died." % who
		LogKinds.ATTACK_BLOCKED:
			text = "The Demon attacked %s, who survived." % who
		LogKinds.CHOSEN:
			text = _choice(data, view)
		LogKinds.TOLD:
			text = _told(data["info"], view, my_id)
		LogKinds.UNDONE:
			text = _undone(data, view, my_id)
	return text


## Nights and days. The other phases say nothing new.
static func _part(data: Dictionary) -> String:
	match data["phase"]:
		Phases.FIRST_NIGHT:
			return "First night"
		Phases.NIGHT:
			return "Night %d" % data["night"]
		Phases.DAWN:
			return "Day %d" % data["night"]
	return ""


static func _votes(data: Dictionary, view: GameView) -> String:
	var who := Wording.player_name(data["player"], view)
	if data["count"] == 0:
		return "%s got no votes." % who
	var voters := Wording.join(data["voters"].map(Wording.player_name.bind(view)))
	var text := "%s got %s: %s." % [who, DayWording.votes(data["count"]), voters]
	if data.has("tied_with"):
		var saved := Wording.player_name(data["tied_with"], view)
		text += " A tie with %s, so nobody is on the block." % saved
	return text


static func _choice(data: Dictionary, view: GameView) -> String:
	var choice: StringName = data["choice"]
	if UNCHANGED.get(data["reason"], &"") == choice:
		return ""
	var is_role := Roles.ALL.has(choice)
	var words := Wording.role_name(choice) if is_role else Wording.player_name(choice, view)
	return CHOICES[data["reason"]] % words


## The info itself is written to whoever learned it, so for anyone else it stands in quotes.
static func _told(info: Dictionary, view: GameView, my_id: StringName) -> String:
	if info["receiver"] == my_id:
		return Wording.info(info, view)
	var who := Wording.player_name(info["receiver"], view)
	if info["kind"] == InfoKinds.GRIMOIRE:
		return "%s saw the Grimoire." % who
	return '%s read: "%s"' % [who, Wording.info(info, view)]


## What the step had written, or else what kind of step it was.
static func _undone(data: Dictionary, view: GameView, my_id: StringName) -> String:
	var texts: Array[String] = []
	for entry: Dictionary in data["entries"]:
		if entry["kind"] != LogKinds.PHASE and entry["kind"] != LogKinds.GRIMOIRE:
			texts.append(of(LogEntry.from_view(entry), view, my_id))
	texts.assign(texts.filter(func(text: String) -> bool: return text != ""))
	if texts.is_empty():
		texts.append("%s." % UndoWording.of_past(data, view))
	return "Taken back: %s" % " ".join(texts)
