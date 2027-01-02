class_name GameWindows
extends Node
## The game screens of some sides of an [OnlineTable], played by pressing their buttons. No `test_`
## prefix, so GUT does not run it.

const HOST := OnlineTable.HOST
const MAIN := preload("res://scenes/main.tscn")

var table: OnlineTable
## By side.
var windows: Dictionary[int, Main] = {}

## Who is on each side, even after they dropped.
var _ids: Array[StringName] = []
var _path := "user://test_windows_%d.cfg" % OS.get_process_id()


func _exit_tree() -> void:
	DirAccess.remove_absolute(_path)


func open(side: int) -> GameScreen:
	var window: Main = MAIN.instantiate()
	window.network = table.sides[side]
	window.settings = Settings.new(_path)
	windows[side] = window
	for i in range(_ids.size(), table.sides.size()):
		_ids.append(table.id(i))
	add_child(window)
	window.game.card.hide()
	return window.game


func game(side: int) -> GameScreen:
	return windows[side].game


func id(side: int) -> StringName:
	return _ids[side]


func panel(side: int) -> PlayerPanel:
	return game(side).player_panel


func teller() -> StorytellerPanel:
	return game(HOST).storyteller_panel


## The day buttons of [param side], or those the Storyteller has for whoever they clicked.
func actions(side: int) -> DayActions:
	return teller().actions if side == HOST else panel(side).actions


## Like a real click, a button that is hidden or disabled does nothing. Returns whether it could be
## pressed.
func press(button: Button) -> bool:
	if not button.is_visible_in_tree() or button.disabled:
		return false
	button.pressed.emit()
	await table.settle()
	return true


## [param side] clicks [param target] in their list or circle.
func click(side: int, target: int) -> bool:
	return await press(game(side).table.token(_ids[target]))


## Double-clicks the middle of [param button] in [param window] with the mouse, wherever it is by
## then. [param viewport] is its own, or the clicks land on what the tests show. With
## [param second], that button is under the mouse by the second click.
static func double_click(
	viewport: SubViewport, window: Main, button: Button, second: Button = null
) -> void:
	if window.get_parent() != viewport:
		viewport.size = Vector2i(640, 360)
		window.reparent(viewport)
	for is_second: bool in [false, true]:
		await window.get_tree().process_frame
		await window.get_tree().process_frame
		var target := second if is_second and second != null else button
		for is_down: bool in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = is_down
			click.double_click = is_second and is_down
			click.position = target.get_global_rect().get_center()
			click.global_position = click.position
			viewport.push_input(click, true)


## Answers "Are you sure?".
func sure(side: int) -> bool:
	return await press(game(side).confirm.yes_button)


## The Storyteller agrees with everything that is asked.
func agree() -> void:
	while teller().question.visible and await press(teller().question.confirm_button):
		pass


## The Storyteller's main button.
func next() -> void:
	await press(teller().next_button)
	await agree()


func next_until(phase: StringName) -> void:
	for i in 60:
		if table.view(HOST).phase() == phase or table.view(HOST).winner() != Winners.NONE:
			return
		await next()


func nominate(side: int, target: int) -> bool:
	return (
		await press(actions(side).nominate_button)
		and await click(side, target)
		and await press(actions(side).choose_button)
		and await sure(side)
	)


func shoot(side: int, target: int) -> bool:
	return (
		await press(actions(side).claim_button)
		and await click(side, target)
		and await press(actions(side).choose_button)
		and await sure(side)
	)


## A whole vote: [param side] nominates, [param voters] raise their hands, and it's closed.
func vote(side: int, target: int, voters: Array) -> void:
	if not await nominate(side, target):
		push_error("Side %d couldn't nominate" % side)
	await agree()
	for voter: int in voters:
		if not await press(actions(voter).hand_button):
			push_error("Side %d couldn't vote" % voter)
	await next()


## Until dawn. [param picks] is who each side clicks.
func play_night(picks: Dictionary) -> void:
	for i in 60:
		var view := table.view(HOST)
		if not Phases.is_night(view.phase()) or view.winner() != Winners.NONE:
			return
		if view.awake().get("pick_count", 0) == 0:
			await next()
			continue
		for side: int in picks:
			if table.id(side) == view.awake()["player"]:
				for target: int in picks[side]:
					await click(side, target)
				await press(panel(side).choose_button)
				await sure(side)
		await agree()
		if not table.view(HOST).awake().is_empty() and table.view(HOST).to_wake().is_empty():
			await next()


## Which sounds started on [param side] since the last time we asked.
func heard(side: int) -> Array:
	var out := []
	for player: AudioStreamPlayer in game(side).sounds.get_children():
		if player.playing:
			out.append(String(player.name))
			player.stop()
	return out


## The ones of the three day buttons that [param side] sees.
func seen_buttons(side: int) -> Array:
	var day := actions(side)
	return (
		[day.nominate_button, day.hand_button, day.claim_button]
		. filter(func(b: Button) -> bool: return b.is_visible_in_tree())
		. map(func(b: Button) -> String: return b.text)
	)
