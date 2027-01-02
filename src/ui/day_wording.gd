class_name DayWording
extends RefCounted

## What everyone reads during the day: what happened last, and what is going on.


## Empty at night and once the game is over.
static func of(view: GameView) -> String:
	var phase := view.phase()
	if not Phases.is_day(phase) and phase != Phases.DUSK:
		return ""
	if not view.waiting().is_empty():
		return Wording.action(view.waiting(), view)
	if phase == Phases.VOTING:
		return _voting(view)

	var lines := [_last_event(view)]
	if phase == Phases.NOMINATIONS:
		lines.append(_block(view))
	return "\n".join(lines.filter(func(line: String) -> bool: return line != ""))


## Who won, or empty.
static func result(view: GameView) -> String:
	if view.winner() == Winners.NONE:
		return ""
	return "%s wins!" % Wording.winner(view.winner()).capitalize()


## Whether the game is over and nothing is secret anymore.
static func is_all_revealed(view: GameView) -> bool:
	return (
		view.winner() != Winners.NONE
		and view.players().all(func(p: Dictionary) -> bool: return p["role"] != &"")
	)


## How often [param id] has nominated someone or claimed something in this game.
static func count_deeds(id: StringName, view: GameView) -> int:
	var deeds := view.log_entries.filter(
		func(e: LogEntry) -> bool:
			return (
				(e.kind == LogKinds.NOMINATED and e.data["nominator"] == id)
				or (e.kind == LogKinds.CLAIMED and e.data["player"] == id)
			)
	)
	return deeds.size()


static func _voting(view: GameView) -> String:
	var vote := view.vote()
	if view.player(vote["nominee"]).get("departed", false):
		return cancelled_vote(Wording.player_name(vote["nominee"], view))
	return (
		"%s nominated %s.\n%s, %d needed."
		% [
			Wording.player_name(vote["nominator"], view),
			Wording.player_name(vote["nominee"], view),
			votes(vote["hands"].size()),
			view.day()["needed"],
		]
	)


## Who will be executed, and what it takes to change that (RULE-24, RULE-25).
static func _block(view: GameView) -> String:
	var day := view.day()
	var doomed := Wording.player_name(day["will_be_executed"], view)
	if day["nominators"].is_empty() or day["nominees"].is_empty():
		var text := "There are no more nominations today."
		return (
			text if day["will_be_executed"] == &"" else "%s will be executed. %s" % [doomed, text]
		)
	if day["will_be_executed"] == &"":
		return "%s are needed to execute someone." % votes(day["needed"])
	# As many are enough, because a tie saves them
	return "%s will be executed, unless someone else gets %s." % [doomed, votes(day["needed"] - 1)]


## The last thing that happened today, or empty.
static func _last_event(view: GameView) -> String:
	var today := _today(view)
	var text := ""
	for i in today.size():
		var data := today[i].data
		var who := Wording.player_name(data.get("player", &""), view)
		match today[i].kind:
			LogKinds.NIGHT_DEATHS:
				var is_old := view.phase() == Phases.NOMINATIONS
				text = "" if is_old else night_deaths(data["players"], view)
			LogKinds.VOTED:
				text = "%s got %s" % [who, votes(data["count"])]
				if data.has("tied_with"):
					var saved := Wording.player_name(data["tied_with"], view)
					text += ", a tie with %s. Nobody is on the block now" % saved
				text += "."
			LogKinds.VOTE_CANCELLED:
				text = cancelled_vote(who)
			LogKinds.CLAIMED:
				var whom := Wording.player_name(data["target"], view)
				var is_hit := i + 1 < today.size() and today[i + 1].kind == LogKinds.DIED
				text = "%s claimed to be the Slayer and shot %s. " % [who, whom]
				text += "%s died." % whom if is_hit else "Nothing happened."
			LogKinds.EXECUTED:
				text = "%s was executed." % who
				if today[i - 1].kind == LogKinds.NOMINATED:
					var virgin := Wording.player_name(today[i - 1].data["player"], view)
					text = "%s nominated %s, and was executed at once." % [who, virgin]
			LogKinds.DEPARTED:
				text = "%s left the game." % who
			LogKinds.WENT_BACK:
				text = "The Storyteller took back the last step."

	var was_executed := today.any(func(e: LogEntry) -> bool: return e.kind == LogKinds.EXECUTED)
	if view.phase() == Phases.DUSK and not was_executed:
		return "Nobody was executed."
	return text


## Everything everyone may know since dawn.
static func _today(view: GameView) -> Array[LogEntry]:
	var out: Array[LogEntry] = []
	for entry in view.log_entries:
		if entry.kind == LogKinds.PHASE and entry.data["phase"] == Phases.DAWN:
			out.clear()
		elif entry.is_public:
			out.append(entry)
	return out


static func night_deaths(ids: Array, view: GameView) -> String:
	if ids.is_empty():
		return "Nobody died last night."
	return "%s died last night." % Wording.join(ids.map(Wording.player_name.bind(view)))


static func cancelled_vote(who: String) -> String:
	return "%s left, so the vote about them doesn't count." % who


static func votes(count: int) -> String:
	return "1 vote" if count == 1 else "%d votes" % count
