class_name Messages
extends RefCounted

## What the screens say about a [RefuseReasons], [StopReasons] or [Announcements] id.

const REFUSED: Dictionary[StringName, String] = {
	RefuseReasons.ROOM_NOT_FOUND: "There is no open room with that code.",
	RefuseReasons.CONNECTION_FAILED: "Couldn't connect. Check your internet and try again.",
	RefuseReasons.CONNECTED_ELSEWHERE: "You connected from another copy of the game.",
	RefuseReasons.WRONG_VERSION: "Your game and theirs are different versions. Update both.",
	RefuseReasons.NAME_EMPTY: "Enter a name first.",
	RefuseReasons.ROOM_FULL: "There is no space left.",
	RefuseReasons.LOOK_TAKEN: "Someone else has that character.",
	RefuseReasons.REMOVED: "The host removed you from the room.",
	RefuseReasons.NOT_ALLOWED: "You can't do that.",
	RefuseReasons.NOT_NOW: "That isn't possible right now.",
	RefuseReasons.SOMEONE_LEFT: "That can't be undone, because someone has left since.",
	RefuseReasons.WAITING: "Wait for the Storyteller, then try again.",
	RefuseReasons.BAD_REQUEST: "That didn't work. Try again.",
}
const STOPPED: Dictionary[StringName, String] = {
	StopReasons.HOST_LEFT: "The game ended without a winner, because the host left.",
	StopReasons.HOST_ENDED_IT: "The host ended the game without a winner.",
	StopReasons.GOOD_WON: "The game ended while you were away. Good won.",
	StopReasons.EVIL_WON: "The game ended while you were away. Evil won.",
}
const ANNOUNCEMENTS: Dictionary[StringName, String] = {
	Announcements.COME_BACK: "Come back to the square",
	Announcements.NOMINATIONS_SOON: "Nominations open soon",
	Announcements.LAST_CHANCE: "Last chance to nominate",
	Announcements.QUIET: "Quiet, please",
	Announcements.BREAK: "Short break",
	Announcements.GO_HOME: "Time to go home",
}


## [param kind] is an [Announcements] id.
static func announcement(kind: StringName) -> String:
	return "Storyteller: %s" % ANNOUNCEMENTS[kind]


## What people call [param phase], a [Phases] id.
static func phase_name(phase: StringName) -> String:
	return String(phase).trim_prefix("PHASE_").capitalize()


## What the Storyteller reads for [param status], a [Statuses] id.
static func status_name(status: StringName) -> String:
	return String(status).trim_prefix("STATUS_").capitalize().to_lower()


static func team_name(team: Teams.Kind) -> String:
	return String(Teams.Kind.find_key(team)).capitalize()
