class_name GameScreen
extends Control

## The game, as a player, a spectator or the Storyteller sees it. Decides what is shown. The parts
## that show it are scenes of their own.

const STORYTELLER_AWAY := "The Storyteller lost their connection. Waiting for them to return."
const ROOM_CLOSED := "The room is closed, so nobody can join or return."
const STORYTELLER_LEFT := "The Storyteller left the game. The host can end it."
const STORYTELLER_LEFT_AT_THE_END := "The Storyteller left. The host can go back to the lobby."

@export var phase_bar: PhaseBar
## The players, for the Storyteller.
@export var circle: PlayerCircle
## The players, for everyone else.
@export var list: PlayerList
@export var list_panel: Control
## What we are, if we have no role.
@export var status_label: Label
@export var message: Label
## Who won.
@export var result_label: Label
## What we do, as a player or as the Storyteller.
@export var player_panel: PlayerPanel
@export var storyteller_panel: StorytellerPanel
## Holds the three above. Hidden while the role card lies over it.
@export var middle: Control
@export var lobby_button: Button
## Turns the role card around.
@export var role_button: Button
## Everyone's log and the way out.
@export var log_button: Button
@export var log_panel: LogPanel
## Hides the list, or shows it. Not for the Storyteller.
@export var players_button: Button
@export var menu_button: Button
@export var menu: GameMenu
@export var sounds: GameSounds
@export var music: GameMusic
## Names what it takes back. Only for the Storyteller, like the next two.
@export var undo_button: Button
@export var tools_button: Button
@export var tools: StorytellerTools
@export var phase_lengths: PhaseLengths
@export var card: RoleCard
@export var confirm: ConfirmPanel

## The one of the two that we see.
var table: PlayerTable

var _network: Main.NetworkScript
## Lies over the game while it's open, like the windows of our own.
var _settings_panel: Control
## The role on the card, or empty before we have one.
var _role_id: StringName
## We had to choose, or could vote.
var _was_needed := false
## The number of the last question we were asked, as the Storyteller.
var _asked := 0
## What stood in the middle last: who won, or that we wait for the Storyteller.
var _news := ""
## We didn't hide the list ourselves. It also shows when we have to choose someone in it.
var _wants_list := true
var _was_over := false


func setup(network: Main.NetworkScript, settings_panel: Control) -> void:
	_network = network
	_settings_panel = settings_panel
	phase_bar.wanted.connect(_network.request)
	player_panel.setup(list)
	player_panel.chosen.connect(_on_chosen)
	player_panel.wanted.connect(_network.request)
	player_panel.wanted_if_sure.connect(_on_player_wanted_if_sure)
	player_panel.actions.started.connect(_refresh_table)
	player_panel.actions.stopped.connect(_refresh_table)
	storyteller_panel.setup(circle)
	storyteller_panel.wanted.connect(_network.request)
	storyteller_panel.wanted_if_sure.connect(_on_wanted_if_sure)
	storyteller_panel.skip_wanted.connect(_on_skip_wanted)
	tools.wanted.connect(_network.request)
	tools.wanted_if_sure.connect(_on_wanted_if_sure)
	tools.lengths_button.pressed.connect(_on_lengths)
	phase_lengths.length_chosen.connect(_on_length_chosen)
	tools_button.pressed.connect(tools.open)
	undo_button.pressed.connect(_on_undo)
	card.visibility_changed.connect(func() -> void: middle.visible = not card.visible)
	lobby_button.pressed.connect(_on_lobby)
	role_button.pressed.connect(_on_role)
	log_button.pressed.connect(log_panel.open)
	players_button.pressed.connect(_on_players)
	menu_button.pressed.connect(menu.open)
	menu.leave_button.pressed.connect(_on_leave)
	visibility_changed.connect(_on_visibility_changed)


## Escape closes what is open first, and only then opens the menu. The panels over the game do that
## themselves. Keys that someone types never come here.
func _unhandled_input(event: InputEvent) -> void:
	if not _is_playing():
		return

	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if card.visible:
			card.hide()
		else:
			menu.open()
	elif event.is_action_pressed(InputActions.SHOW_LOG, false, true) and log_panel.visible:
		log_panel.hide()
	elif _is_in_front():
		_use_key(event)


func _use_key(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.SHOW_LOG, false, true):
		log_panel.open()
	elif event.is_action_pressed(InputActions.SHOW_ROLE, false, true) and role_button.visible:
		_on_role()
	elif event.is_action_pressed(InputActions.SHOW_PLAYERS, false, true):
		if players_button.visible and not players_button.disabled:
			_on_players()


## Not while we look for the host again.
func _is_playing() -> bool:
	return _network.my_id != &"" and is_visible_in_tree()


## Whether no window lies over the game.
func _is_in_front() -> bool:
	var windows := [confirm, tools, phase_lengths, log_panel, menu, _settings_panel]
	return _is_playing() and not windows.any(func(w: Control) -> bool: return w.visible)


func open() -> void:
	_role_id = &""
	_was_needed = false
	_asked = 0
	_news = ""
	_wants_list = true
	_was_over = false
	player_panel.open()
	card.hide()
	confirm.hide()
	tools.hide()
	phase_lengths.hide()
	log_panel.clear()
	menu.hide()
	sounds.clear()
	music.clear()


func refresh() -> void:
	var view := _network.view
	var is_over := view.winner() != Winners.NONE
	# The roles are shown in it
	if is_over and not _was_over:
		_wants_list = true
	_was_over = is_over
	phase_bar.update(view, _is_storyteller())
	_refresh_table()
	table.update(view, _network.room, _network.my_id)
	log_panel.update(view, _network.my_id)
	sounds.update(view, _network.my_id)
	music.update(view)
	_refresh_role(view.role_id())
	_refresh_panels(view)
	# Now we know whether we have to choose
	_refresh_table()
	status_label.text = _status()
	result_label.text = DayWording.result(view)
	result_label.visible = result_label.text != ""

	message.text = _storyteller_news()
	if message.text == "" and _network.room.is_closed:
		message.text = ROOM_CLOSED
	message.visible = message.text != ""
	# The card would cover it
	var news := message.text + result_label.text
	if news != "" and news != _news:
		card.hide()
	_news = news
	status_label.visible = status_label.text != ""
	lobby_button.visible = _network.is_host() and (is_over or _network.room.is_waiting())
	lobby_button.text = "Back to the lobby" if is_over else "End the game"


## Why nothing happens, if the Storyteller isn't there (NET-13).
func _storyteller_news() -> String:
	if not _network.room.is_waiting():
		return ""
	# Nobody can return to a closed room, so there they are as good as gone
	if _network.room.storyteller_id != &"" and not _network.room.is_closed:
		return STORYTELLER_AWAY
	var is_over := _network.view.winner() != Winners.NONE
	return STORYTELLER_LEFT_AT_THE_END if is_over else STORYTELLER_LEFT


## The circle for the Storyteller, or the list, which leaves room for the rest. Only the list can be
## hidden, and not while we choose someone in it (PLAY-24).
func show_table(is_storyteller: bool) -> void:
	table = circle if is_storyteller else list
	circle.visible = is_storyteller
	var is_choosing := player_panel.is_choosing()
	list_panel.visible = not is_storyteller and (_wants_list or is_choosing)
	players_button.visible = not is_storyteller
	players_button.disabled = is_choosing


func _refresh_table() -> void:
	show_table(_is_storyteller())


func show_refusal(text: String) -> void:
	message.text = text
	message.show()
	UiTween.wobble(message)


## Opens the card by itself only when there is something new on it: at the start, and for a new Imp.
func _refresh_role(role_id: StringName) -> void:
	role_button.visible = role_id != &""
	if role_id == &"":
		card.hide()
	elif role_id != _role_id:
		_role_id = role_id
		log_panel.hide()
		card.open(RoleDef.load_by_id(role_id))


func _is_storyteller() -> bool:
	return _network.my_id == _network.room.storyteller_id


func _refresh_panels(view: GameView) -> void:
	storyteller_panel.visible = _is_storyteller()
	player_panel.visible = not _is_storyteller()
	undo_button.visible = _is_storyteller()
	tools_button.visible = _is_storyteller()
	if _is_storyteller():
		var asked: int = view.question().get("number", 0)
		if asked != 0 and asked != _asked:
			_asked = asked
			log_panel.hide()
		storyteller_panel.update(view, _network.room)
		tools.update(view)
		phase_lengths.update(_network.room.phase_seconds, true)
		var undoing := UndoWording.of(view.undo(), view)
		undo_button.disabled = undoing == ""
		undo_button.text = "Undo" if undoing == "" else "Undo: %s" % undoing
		return

	player_panel.update(view, _network.my_id, _network.room.storyteller_id != &"")
	confirm.refresh()
	# The card or the log would cover what they have to do now
	var is_choosing := not view.awake().is_empty() and view.waiting().is_empty()
	var is_needed := is_choosing or player_panel.actions.can(RequestKinds.RAISE_HAND)
	if is_needed and not _was_needed:
		card.hide()
		log_panel.hide()
	_was_needed = is_needed


func _status() -> String:
	if _is_storyteller():
		return ""
	if _network.view.phase() == Phases.SETUP:
		return ""

	# Whoever was marked as gone is still in the game, but can only watch it (NET-11)
	var me := _network.view.player(_network.my_id)
	if me.is_empty() or me["departed"]:
		return "You are watching."
	return ""


func _on_chosen(targets: Array[StringName]) -> void:
	var names := Wording.join(targets.map(Wording.player_name.bind(_network.view)))
	var pick := _network.request.bind(RequestKinds.PICK, {"targets": targets})
	confirm.ask("Choose %s?" % names, "Choose", pick, player_panel.has_choice)


## The same as [method _on_wanted_if_sure], but only while we can still nominate or claim.
func _on_player_wanted_if_sure(
	question: String, yes: String, kind: StringName, data: Dictionary
) -> void:
	confirm.ask(question, yes, _network.request.bind(kind, data), player_panel.has_choice)


func _on_wanted_if_sure(question: String, yes: String, kind: StringName, data: Dictionary) -> void:
	confirm.ask(question, yes, _network.request.bind(kind, data))


func _on_skip_wanted(player: StringName) -> void:
	var who := Wording.player_name(player, _network.view)
	var skip := storyteller_panel.skip.bind(player)
	confirm.ask("Let %s sleep without choosing?" % who, "Skip", skip)


## Asks first if people can't forget it anymore (ST-14).
func _on_undo() -> void:
	var step := _network.view.undo()
	if step["was_seen"]:
		var text := "People have already seen this. Take back %s?"
		var undoing := UndoWording.of(step, _network.view)
		confirm.ask(text % undoing, "Take it back", _undo_if_still.bind(step))
	else:
		_network.request(RequestKinds.UNDO, {"number": step["number"]})


## Something else may have happened while they were asked, and undo would take back that instead.
func _undo_if_still(step: Dictionary) -> void:
	if _network.view.undo() == step:
		_network.request(RequestKinds.UNDO, {"number": step["number"]})
	else:
		show_refusal("Something else happened meanwhile, so nothing was taken back.")


func _on_lengths() -> void:
	tools.hide()
	phase_lengths.open()


func _on_length_chosen(phase: StringName, seconds: float) -> void:
	_network.request(RequestKinds.SET_PHASE_SECONDS, {"phase": phase, "seconds": seconds})


func _on_role() -> void:
	if card.visible:
		card.hide()
	else:
		card.open(RoleDef.load_by_id(_role_id))


func _on_players() -> void:
	_wants_list = not _wants_list
	_refresh_table()


func _on_lobby() -> void:
	var back := _network.request.bind(RequestKinds.BACK_TO_LOBBY)
	if _network.view.winner() == Winners.NONE:
		confirm.ask("End the game without a winner?", "End the game", back, _can_end_early)
	elif not DayWording.is_all_revealed(_network.view):
		confirm.ask("Go back before every role is shown?", "Go back", back)
	else:
		back.call()


## Only while the Storyteller is away, and nobody has won (NET-13).
func _can_end_early() -> bool:
	return _network.room.is_waiting() and _network.view.winner() == Winners.NONE


## Time doesn't stop for a game we left.
func _on_visibility_changed() -> void:
	if not visible:
		sounds.clear()
		music.clear()


func _on_leave() -> void:
	confirm.ask("Leave the game? You can't come back to it.", "Leave", _network.leave_room)
