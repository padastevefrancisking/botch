class_name Wording
extends RefCounted

## Turns the ids and numbers of a [GameView] into sentences: what players learn, and what the
## Storyteller has to decide.

## What a role is asked to do when it wakes, by the role they think they have.
const PICKS: Dictionary[StringName, String] = {
	Roles.POISONER: "Choose a player to poison.",
	Roles.MONK: "Choose a player to protect.",
	Roles.IMP: "Choose a player to kill.",
	Roles.RAVENKEEPER: "Choose a player to learn their role.",
	Roles.FORTUNE_TELLER: "Choose 2 players. Is one of them the Demon?",
	Roles.BUTLER: "Choose your Master.",
}
## The Storyteller's next step in each phase. At night it depends on who is awake.
const NEXT_STEPS: Dictionary[StringName, String] = {
	Phases.FIRST_NIGHT: "End the night",
	Phases.NIGHT: "End the night",
	Phases.DAWN: "Start the talks",
	Phases.TALKS: "Start the discussion",
	Phases.DISCUSSION: "Open nominations",
	Phases.VOTING: "Close the vote",
	Phases.NOMINATIONS: "End the day",
	Phases.EXECUTION: "Go to dusk",
	Phases.DUSK: "Start the night",
}
const NONE_IN_PLAY := "Nobody: none in play"


static func role_name(role_id: StringName) -> String:
	return RoleDef.load_by_id(role_id).display_name


static func player_name(id: StringName, view: GameView) -> String:
	return view.player(id).get("name", "someone")


## Such as "Ana (Drunk)". With [param key] "believed_id", the role they think they have. Only for
## the Storyteller.
static func with_role(id: StringName, view: GameView, key := "role_id") -> String:
	for page: Dictionary in view.grimoire():
		if page["player"] == id:
			return "%s (%s)" % [player_name(id, view), role_name(page[key])]
	return player_name(id, view)


## Such as "Ana, Ben and Cy". The last two are joined by [param last].
static func join(parts: Array, last := "and") -> String:
	if parts.size() < 2:
		return "".join(parts)
	return "%s %s %s" % [", ".join(parts.slice(0, -1)), last, parts[-1]]


## What someone learns, from [method Info.to_view], said to them.
static func info(told: Dictionary, view: GameView) -> String:
	var names: Array = told.get("among", []).map(_name_for.bind(told["receiver"], view))
	match told["kind"]:
		InfoKinds.COUNT:
			return _count(told, names)
		InfoKinds.PAIR:
			return _pairs(told)
		InfoKinds.EVIL:
			return _evil(told, view)
		InfoKinds.GRIMOIRE:
			return "\n".join(told["entries"].map(page.bind(view)))
	return _who_is_it(told, names, view)


## What a player did, from [method GameAction.to_view], or an empty text for the Storyteller's own.
static func action(done: Dictionary, view: GameView) -> String:
	if done["player"] == &"":
		return ""

	var who := player_name(done["player"], view)
	var whom := join(done["targets"].map(player_name.bind(view)))
	match done["kind"]:
		RequestKinds.PICK:
			return "%s chose %s." % [who, whom]
		RequestKinds.NOMINATE:
			return "%s nominates %s." % [who, whom]
		RequestKinds.CLAIM:
			return "%s claims to be the Slayer, and shoots %s." % [who, whom]
	return ""


## What the Storyteller has to decide, from [method GameView.question].
static func question(asked: Dictionary, view: GameView) -> String:
	if asked.has("winner"):
		if asked["winner"] == Winners.NONE:
			return "Is that all right?"
		return "This ends the game: %s wins." % winner(asked["winner"])
	if asked.has("info"):
		return "%s will read:" % with_role(asked["info"]["receiver"], view)
	return _choice(asked, view)


static func winner(id: StringName) -> String:
	return "good" if id == Winners.GOOD else "evil"


static func _choice(asked: Dictionary, view: GameView) -> String:
	var about := player_name(asked["about"], view)
	match asked["reason"]:
		ChoiceReasons.DRUNK_FAKE_ROLE:
			return "%s is the Drunk. Which role do they think they have?" % about
		ChoiceReasons.RED_HERRING:
			return "%s is the Fortune Teller. Who looks like the Demon to them?" % about
		ChoiceReasons.MAYOR_REDIRECT:
			return "%s, the Mayor, is attacked. Who dies instead?" % about
		ChoiceReasons.IMP_STARPASS:
			return "%s, the Imp, died. Who is the new Imp?" % about
		ChoiceReasons.RECLUSE_MISREGISTER, ChoiceReasons.SPY_MISREGISTER:
			return _registers(asked, view)
	return ""


## Says which ability asks, and what it wants to know (RULE-63).
static func _registers(asked: Dictionary, view: GameView) -> String:
	var text := (
		"Which role does %s look like to %s?"
		% [with_role(asked["about"], view), with_role(asked["viewer"], view)]
	)
	if asked["looking_for"] != &"":
		text += " They look for %s." % _reveal_words(asked["looking_for"])
	if asked["beside"] != &"":
		text += " This is about the pair with %s." % player_name(asked["beside"], view)
	return text


## Info that says who has a role, or whether one of them does.
static func _who_is_it(told: Dictionary, names: Array, view: GameView) -> String:
	match told["kind"]:
		InfoKinds.IDENTITY:
			var subject := _name_for(told["subject"], told["receiver"], view)
			var verb := "are" if told["subject"] == told["receiver"] else "is"
			return _sentence("%s %s %s." % [subject, verb, _reveal(told)])
		InfoKinds.ONE_OF:
			return _sentence("%s is %s." % [join(names, "or"), _reveal(told)])
		InfoKinds.YES_NO:
			var answer := "Yes" if told["yes"] else "No"
			return "Is %s one of %s? %s." % [_reveal(told), join(names), answer]
	return ""


static func _count(told: Dictionary, names: Array) -> String:
	var count: int = told["count"]
	var is_one := count == 1
	# Nobody in particular means everyone in play
	if names.is_empty():
		if count == 0:
			# Only a Townsfolk is ever told this about Townsfolk, and they don't count themself
			var is_own: bool = told["reveal_id"] == Teams.get_id(Teams.Kind.TOWNSFOLK)
			var who := "other " if is_own else ""
			return "No %s%s is in play." % [who, _reveal(told).get_slice(" ", 1)]
		return "%d in play: %s." % [count, _reveal(told)]

	var amount := "None" if count == 0 else str(count)
	return (
		"%s: %s of them %s %s."
		% [_sentence(join(names)), amount, "is" if is_one or count == 0 else "are", _reveal(told)]
	)


static func _pairs(told: Dictionary) -> String:
	var count: int = told["count"]
	if count == 0:
		return "No %s players sit next to each other." % _reveal(told)
	if count == 1:
		return "There is 1 pair of %s players next to each other." % _reveal(told)
	return "There are %d pairs of %s players next to each other." % [count, _reveal(told)]


static func _evil(told: Dictionary, view: GameView) -> String:
	var minions: Array = told["minions"].map(player_name.bind(view))
	if told["demon"] != told["receiver"]:
		var text := "The Demon is %s." % player_name(told["demon"], view)
		if not minions.is_empty():
			text += " You are a Minion together with %s." % join(minions)
		return text

	var who := "You have no Minions."
	if not minions.is_empty():
		var title := "Your Minion is %s." if minions.size() == 1 else "Your Minions are %s."
		who = title % join(minions)
	var bluffs: Array = told["bluffs"].map(role_name)
	return who + " Not in play: %s." % join(bluffs)


## One line of the Grimoire, as the Spy reads it.
static func page(seen: Dictionary, view: GameView) -> String:
	var line := "%s: %s" % [player_name(seen["player"], view), role_name(seen["role_id"])]
	if seen["believed_id"] != seen["role_id"]:
		line += " (%s)" % role_name(seen["believed_id"])
	var notes: Array = seen["statuses"].map(Messages.status_name)
	if not seen["alive"]:
		notes.push_front("dead")
	return line if notes.is_empty() else "%s, %s" % [line, ", ".join(notes)]


static func _name_for(id: StringName, receiver: StringName, view: GameView) -> String:
	return "you" if id == receiver else player_name(id, view)


static func _reveal(told: Dictionary) -> String:
	return _reveal_words(told["reveal_id"])


## A role, a team, or a side: [method Reveal.id].
static func _reveal_words(id: StringName) -> String:
	if Roles.ALL.has(id):
		return "the %s" % role_name(id)
	for team in Teams.ALL:
		if id == Teams.get_id(team):
			var words := Messages.team_name(team)
			if team == Teams.Kind.DEMON:
				return "the " + words
			return ("an " if team == Teams.Kind.OUTSIDER else "a ") + words
	return String(id).to_lower()


static func _sentence(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)
