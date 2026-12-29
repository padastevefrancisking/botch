class_name PlayerTable
extends Control

## Everyone who plays, in seat order. Can also ask us to choose some of them. Keeps the token of
## everyone who stays, so what we chose isn't lost when something else changes.
## [PlayerCircle] and [PlayerList] decide where each of them goes.

## We chose someone, or let go of them. See [member selection].
signal selection_changed

## One player: a [PlayerToken].
@export var token_scene: PackedScene

## Who we have chosen so far, the first one first.
var selection: Array[StringName] = []

## How many we may choose. 0 while nobody asks.
var _wanted := 0
var _allowed: Array = []
var _tokens: Dictionary[StringName, PlayerToken] = {}


func _ready() -> void:
	resized.connect(_place_tokens)


## Shows what [param view] tells about each player. [param my_id] is us.
func update(view: GameView, room: Room, my_id: StringName) -> void:
	var players := view.players()
	var ids := players.map(func(p: Dictionary) -> StringName: return p["id"])
	for id: StringName in _tokens.keys():
		if not ids.has(id):
			_tokens[id].queue_free()
			remove_child(_tokens[id])
			_tokens.erase(id)

	for i in ids.size():
		if not _tokens.has(ids[i]):
			_add_token(ids[i])
		move_child(_tokens[ids[i]], i)
		var page := _page_of(ids[i], view)
		var member := room.member_by_id(ids[i])
		var marks := PlayerMarks.of(players[i], page, member, view)
		_tokens[ids[i]].show_player(players[i], page, member, marks)
		_tokens[ids[i]].show_as_me(ids[i] == my_id)
	_place_tokens()


## Null if they don't play.
func token(player_id: StringName) -> PlayerToken:
	return _tokens.get(player_id)


## In seat order.
func tokens() -> Array[PlayerToken]:
	var out: Array[PlayerToken] = []
	out.assign(get_children())
	return out


## Lets us choose up to [param count] players out of [param allowed], a list of their ids. Starts
## with [param chosen].
func choose(count: int, allowed: Array, chosen := []) -> void:
	_wanted = count
	_allowed = allowed
	selection.assign(chosen)
	_show_selection()


## Changes who may be chosen, such as when someone leaves. Whoever we chose stays, if they still can
## be.
func allow(allowed: Array) -> void:
	choose(_wanted, allowed, selection.filter(allowed.has))


func stop_choosing() -> void:
	choose(0, [])


func _add_token(id: StringName) -> void:
	var added: PlayerToken = token_scene.instantiate()
	added.pressed.connect(_on_pressed.bind(id))
	add_child(added)
	_tokens[id] = added
	_show_selection()


func _on_pressed(id: StringName) -> void:
	if _wanted == 0:
		return

	if selection.has(id):
		selection.erase(id)
	else:
		selection.append(id)
		# One too many, so the first one makes room
		if selection.size() > _wanted:
			selection.pop_front()
	_show_selection()
	selection_changed.emit()


func _show_selection() -> void:
	for id in _tokens:
		var button := _tokens[id]
		button.toggle_mode = _wanted > 0
		button.focus_mode = FOCUS_ALL if _wanted > 0 else FOCUS_NONE
		button.disabled = _wanted > 0 and not _allowed.has(id)
		button.modulate.a = 0.4 if button.disabled else 1.0
		button.set_pressed_no_signal(selection.has(id))


## Their page in the Grimoire, or empty if we can't see it.
func _page_of(id: StringName, view: GameView) -> Dictionary:
	for page: Dictionary in view.grimoire():
		if page["player"] == id:
			return page
	return {}


## Puts every token in its place.
func _place_tokens() -> void:
	pass
