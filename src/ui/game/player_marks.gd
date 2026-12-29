class_name PlayerMarks
extends RefCounted

## What there is to say about a player in a [PlayerTable]. A mark is one of the ids below, or a
## [Statuses] id, which only the Storyteller gets to see.

const HAND_UP := &"MARK_HAND_UP"
const ON_BLOCK := &"MARK_ON_BLOCK"
const LEFT := &"MARK_LEFT"
const RECONNECTING := &"MARK_RECONNECTING"
const DEAD := &"MARK_DEAD"
## Dead, and their last vote is used.
const NO_VOTE := &"MARK_NO_VOTE"
## The Storyteller wrote a note about them.
const NOTE := &"MARK_NOTE"

const WORDS: Dictionary[StringName, String] = {
	HAND_UP: "hand up",
	ON_BLOCK: "on the block",
	LEFT: "left the game",
	RECONNECTING: "reconnecting",
	DEAD: "dead",
	NO_VOTE: "no vote",
	NOTE: "note",
}


static func words(mark: StringName) -> String:
	return WORDS[mark] if WORDS.has(mark) else Messages.status_name(mark)


## Everything that [param view] says about [param player], the most important first. [param page] is
## their page in the Grimoire, or empty.
static func of(
	player: Dictionary, page: Dictionary, member: Member, view: GameView
) -> Array[StringName]:
	var id: StringName = player["id"]
	# Whoever only lost their connection is still a member
	if player["departed"] or member == null:
		return [LEFT]

	var is_dead: bool = not player["alive"]
	var marks := {
		HAND_UP: view.vote().get("hands", []).has(id),
		ON_BLOCK: view.on_block() == id,
		RECONNECTING: not member.is_online,
		DEAD: is_dead,
		NO_VOTE: is_dead and not player["has_ghost_vote"],
	}
	var out: Array[StringName] = []
	out.assign(marks.keys().filter(func(mark: StringName) -> bool: return marks[mark]))
	out.append_array(page.get("statuses", []))
	if page.get("note", "") != "":
		out.append(NOTE)
	return out


## The short note next to their name: only the first of [param marks], or it gets messy. Statuses
## are always all there. Dead isn't, because the player's figure and name show it.
static func note(marks: Array[StringName]) -> String:
	var shown := marks.filter(func(mark: StringName) -> bool: return mark != DEAD)
	var out: Array[String] = []
	for mark: StringName in shown:
		if out.is_empty() or not WORDS.has(mark):
			out.append(words(mark))
	return ", ".join(out)
