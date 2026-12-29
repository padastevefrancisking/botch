class_name DayActions
extends VBoxContainer

## The buttons to nominate, vote and claim. For ourselves, or for a player when the Storyteller
## acts for them (ST-16). Only shows what the rules allow right now. The host checks it again.

signal wanted(kind: StringName, data: Dictionary)
## The same, but only after "Are you sure?" (ST-14).
signal wanted_if_sure(question: String, yes: String, kind: StringName, data: Dictionary)
## We choose a player now, in the [PlayerTable].
signal started
## We no longer choose a player, so the [PlayerTable] is free for something else.
signal stopped

@export var buttons: Control
@export var nominate_button: Button
@export var claim_button: Button
@export var hand_button: Button
## Shown instead of the buttons while choosing who to nominate or shoot.
@export var choosing: Control
@export var hint: Label
@export var choose_button: Button
@export var cancel_button: Button

var _table: PlayerTable
var _view: GameView
## Who nominates, votes and claims.
var _actor: StringName
var _is_for_other := false
## What we choose a player for, a [RequestKinds] id, or empty.
var _kind: StringName
var _targets := []
## What the actor had done when we began to choose.
var _deeds := 0


func setup(table: PlayerTable) -> void:
	_table = table
	table.selection_changed.connect(_refresh)
	nominate_button.pressed.connect(_start_choosing.bind(RequestKinds.NOMINATE))
	claim_button.pressed.connect(_start_choosing.bind(RequestKinds.CLAIM))
	hand_button.pressed.connect(_on_hand)
	choose_button.pressed.connect(_on_choose)
	cancel_button.pressed.connect(_stop_choosing)


## [param actor] is a player's id, or anyone else's to show nothing.
func update(view: GameView, actor: StringName, is_for_other := false) -> void:
	var is_same := actor == _actor
	_view = view
	_actor = actor
	_is_for_other = is_for_other
	if is_choosing():
		var is_done := DayWording.count_deeds(actor, view) != _deeds
		if not is_same or is_done or not can(_kind):
			_stop_choosing()
		elif _targets != _allowed_targets():
			_offer_targets(_table.selection.duplicate())
	_refresh()


## Hides everything, when something else already took the table.
func close() -> void:
	_kind = &""
	_actor = &""
	_refresh()


func is_choosing() -> bool:
	return _kind != &""


## Whether the actor may ask for [param kind] now. The host's [Requests] follow the same rules.
func can(kind: StringName) -> bool:
	var player := _view.player(_actor)
	if player.is_empty() or player["departed"]:
		return false
	if kind == RequestKinds.RAISE_HAND:
		var may_vote: bool = player["alive"] or player["has_ghost_vote"]
		return _view.phase() == Phases.VOTING and may_vote
	# One at a time (ST-12)
	if not _view.waiting().is_empty() or not Phases.is_day(_view.phase()):
		return false
	if kind == RequestKinds.NOMINATE:
		return _view.day()["nominators"].has(_actor) and not _view.day()["nominees"].is_empty()
	return player["alive"]


func _allowed_targets() -> Array:
	if _kind == RequestKinds.NOMINATE:
		return _view.day()["nominees"]
	var there := _view.players().filter(func(p: Dictionary) -> bool: return not p["departed"])
	return there.map(func(p: Dictionary) -> StringName: return p["id"])


func _start_choosing(kind: StringName) -> void:
	_kind = kind
	_deeds = DayWording.count_deeds(_actor, _view)
	_offer_targets([])
	_refresh()
	started.emit()


## Whoever is [param chosen] already stays, if they still can be.
func _offer_targets(chosen: Array) -> void:
	_targets = _allowed_targets()
	_table.choose(1, _targets, chosen.filter(_targets.has))


func _stop_choosing() -> void:
	_kind = &""
	_refresh()
	stopped.emit()


func _refresh() -> void:
	if _view == null:
		return

	buttons.visible = not is_choosing()
	choosing.visible = is_choosing()
	nominate_button.visible = can(RequestKinds.NOMINATE)
	claim_button.visible = can(RequestKinds.CLAIM)
	hand_button.visible = can(RequestKinds.RAISE_HAND)
	hand_button.text = _hand_text()
	visible = nominate_button.visible or claim_button.visible or hand_button.visible
	if not is_choosing():
		return

	var is_nominating := _kind == RequestKinds.NOMINATE
	hint.text = "Click a player to %s." % ("nominate" if is_nominating else "shoot as the Slayer")
	choose_button.disabled = _table.selection.is_empty()
	choose_button.text = _verb()
	if not choose_button.disabled:
		choose_button.text += " " + Wording.player_name(_table.selection[0], _view)


func _verb() -> String:
	return "Nominate" if _kind == RequestKinds.NOMINATE else "Shoot"


func _hand_text() -> String:
	if _is_hand_up():
		return "Lower hand"
	var is_alive: bool = _view.player(_actor).get("alive", true)
	return "Raise hand" if is_alive else "Use last vote"


func _is_hand_up() -> bool:
	return _view.vote().get("hands", []).has(_actor)


## Not something to be sure about first, as they can lower it again. Says which vote it's for, as
## that one may close before the host hears of it.
func _on_hand() -> void:
	var kind := RequestKinds.LOWER_HAND if _is_hand_up() else RequestKinds.RAISE_HAND
	wanted.emit(kind, _for_actor({"nominee": _view.vote().get("nominee", &"")}))


func _on_choose() -> void:
	var target: StringName = _table.selection[0]
	var text := "%s %s" % [_verb(), Wording.player_name(target, _view)]
	if _kind == RequestKinds.CLAIM:
		text = "Claim to be the Slayer and shoot %s" % Wording.player_name(target, _view)
	if _is_for_other:
		text += " for %s" % Wording.player_name(_actor, _view)
	wanted_if_sure.emit(text + "?", _verb(), _kind, _for_actor({"target": target}))


## Only the Storyteller has to say who it's for.
func _for_actor(data: Dictionary) -> Dictionary:
	if _is_for_other:
		data["player"] = _actor
	return data
