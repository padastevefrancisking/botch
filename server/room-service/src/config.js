/** How rooms behave. The game's own copy of the shared values is constants/net_config.gd. */

/** No 0 O 1 I L, because they look alike (NET-02). */
export const CODE_LETTERS = "23456789ABCDEFGHJKMNPQRSTUVWXYZ";
export const CODE_LENGTH = 6;

/** 15 players, 1 Storyteller and 10 spectators (NET-09). */
export const MAX_PEOPLE = 26;

/** How long a lost host may take to come back before someone else hosts (NET-08). Getting back online
 * takes a while after the internet itself has returned. */
export const HOST_WAIT_MS = 45_000;
/** How long a room stays open with nobody in it (NET-15). */
export const EMPTY_WAIT_MS = 60_000;
/** Games send "ping" every 5 seconds. Someone silent for this long is gone, even if their
 * connection still looks open, as when their computer lost power. */
export const SILENT_MS = 15_000;

/** Introductions are a few thousand characters. Anything much bigger isn't one. */
export const MAX_MESSAGE_LENGTH = 32_768;

/** Why someone is refused. Same ids as constants/refuse_reasons.gd. */
export const Reasons = {
	ROOM_NOT_FOUND: "REFUSED_ROOM_NOT_FOUND",
	ROOM_FULL: "REFUSED_ROOM_FULL",
	WRONG_VERSION: "REFUSED_WRONG_VERSION",
	BAD_REQUEST: "REFUSED_BAD_REQUEST",
};
