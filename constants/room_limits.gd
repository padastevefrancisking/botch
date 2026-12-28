class_name RoomLimits
extends RefCounted

## How many people fit in a room, besides the Storyteller (NET-09), and how long names may be.

const PLAYERS := 15
## A game needs this many (RULE-03), so there are never fewer seats.
const MIN_PLAYERS := 5
const SPECTATORS := 10
const NAME_LENGTH := 20
