class_name RequestKinds
extends RefCounted

## What someone may ask the host to do (NET-04). Sent with [code]Network.request()[/code] and
## answered by [Requests], which says what data each one needs.

# In the lobby: anyone for themselves, or the Storyteller for someone else
const TAKE_SEAT := &"REQUEST_TAKE_SEAT"
const LEAVE_SEAT := &"REQUEST_LEAVE_SEAT"

# In the lobby: anyone
const SET_LOOK := &"REQUEST_SET_LOOK"

# In the lobby: the host or the Storyteller
const GIVE_STORYTELLER := &"REQUEST_GIVE_STORYTELLER"

# In the lobby: the host
const REMOVE_MEMBER := &"REQUEST_REMOVE_MEMBER"

# In the lobby: the Storyteller
const SET_SEAT_COUNT := &"REQUEST_SET_SEAT_COUNT"
const MOVE_SEAT := &"REQUEST_MOVE_SEAT"
const ASSIGN_ROLE := &"REQUEST_ASSIGN_ROLE"
const SHUFFLE_ROLES := &"REQUEST_SHUFFLE_ROLES"
const RANDOM_ROLES := &"REQUEST_RANDOM_ROLES"
const START_GAME := &"REQUEST_START_GAME"

# In the lobby and in the game: the Storyteller
const SET_PHASE_SECONDS := &"REQUEST_SET_PHASE_SECONDS"

# In the game: players, or the Storyteller for one of them
const NOMINATE := &"REQUEST_NOMINATE"
const RAISE_HAND := &"REQUEST_RAISE_HAND"
const LOWER_HAND := &"REQUEST_LOWER_HAND"
const CLAIM := &"REQUEST_CLAIM"
const PICK := &"REQUEST_PICK"

# In the game: the Storyteller
const NEXT_PHASE := &"REQUEST_NEXT_PHASE"
const WAKE_NEXT := &"REQUEST_WAKE_NEXT"
const GIVE_INFO := &"REQUEST_GIVE_INFO"
const PAUSE_TIMER := &"REQUEST_PAUSE_TIMER"
const CHANGE_TIMER := &"REQUEST_CHANGE_TIMER"
const RESTART_TIMER := &"REQUEST_RESTART_TIMER"
const DECLARE_WINNER := &"REQUEST_DECLARE_WINNER"
const CONFIRM := &"REQUEST_CONFIRM"
const SEND_BACK := &"REQUEST_SEND_BACK"
const UNDO := &"REQUEST_UNDO"
const REVEAL_ROLES := &"REQUEST_REVEAL_ROLES"
const MARK_GONE := &"REQUEST_MARK_GONE"
const SET_NOTE := &"REQUEST_SET_NOTE"
const ANNOUNCE := &"REQUEST_ANNOUNCE"

# In the game: the host
const BACK_TO_LOBBY := &"REQUEST_BACK_TO_LOBBY"
