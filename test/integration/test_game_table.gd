extends GutTest
## IT-TABLE and IT-CARD: the players at the table, the phase and the role card, as each person sees
## them. Side 0 is the host and the Storyteller.

const HOST := OnlineTable.HOST
const IMP := 1
const POISONER := 2
const MONK := 3
const EMPATH := 4
const DRUNK := 5
const SLAYER := 6
const ROLE_IDS := [Roles.IMP, Roles.POISONER, Roles.MONK, Roles.EMPATH, Roles.DRUNK, Roles.SLAYER]
const STATUSES: Array[StringName] = [
	Statuses.POISONED,
	Statuses.PROTECTED,
	Statuses.MASTER,
	Statuses.RED_HERRING,
	Statuses.ABILITY_USED,
]
const MAIN := preload("res://scenes/main.tscn")

var _table: OnlineTable
var _path := "user://test_table_%d.cfg" % OS.get_process_id()


func before_each() -> void:
	_table = add_child_autofree(OnlineTable.new())


func after_each() -> void:
	await _table.close()
	DirAccess.remove_absolute(_path)


func test_it_table_01_everyone_fits_on_the_screen() -> void:
	await _table.open(0)
	var room := _table.host_room()
	var window := _open_window(HOST)
	# The size everything is made for. The tests' own window is larger
	window.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	window.size = Vector2(640, 360)
	var game := window.game
	game.show()
	for count in range(RoomLimits.MIN_PLAYERS, RoomLimits.PLAYERS + 1):
		var state := _crowd(room, count)
		for is_storyteller: bool in [false, true]:
			var view := GameView.new()
			view.apply({"state": state if is_storyteller else _without(state, "grimoire")})
			game.show_table(is_storyteller)
			if not is_storyteller:
				# At the end, the longest role is shown next to the name
				var over := GameView.new()
				over.apply({"state": _revealed(state)})
				game.table.update(over, room, &"guest0")
				await wait_process_frames(2)
				_assert_no_overlap(game.table, count)
				var row := game.table.token(&"guest0")
				assert_eq(row.role_label.text, "Fortune Teller")
				assert_gte(row.role_label.size.x, row.role_label.get_minimum_size().x)
			game.table.update(view, room, &"guest0")
			await wait_process_frames(2)
			_assert_no_overlap(game.table, count)
			assert_eq(game.size, Vector2(640, 360))
			var needed := (game.get_node("Margin") as Control).get_combined_minimum_size()
			assert_lte(needed.x, 640.0)
			assert_lte(needed.y, 360.0)

			var token := game.table.token(&"guest0")
			assert_string_contains(token.tooltip_text, "Wwwwwwwwwwwwwwwwww00", "the whole name")
			assert_string_contains(
				token.tooltip_text, "hand up, on the block, reconnecting, dead, no vote"
			)
			assert_eq(token.tooltip_text.contains("poisoned"), is_storyteller)
			assert_eq(token.tooltip_text.contains("Drunk"), is_storyteller)


func test_it_table_02_rule_12_night_deaths_stay_hidden() -> void:
	await _start()
	var teller := _open_window(HOST).game
	var victim := _open_window(MONK).game
	var other := _open_window(EMPATH).game
	await _table.next_phase(Phases.NIGHT)
	await _table.play_night({POISONER: [IMP], MONK: [EMPATH], IMP: [MONK], EMPATH: [], DRUNK: []})
	assert_true(_table.player(MONK).alive, "the Imp was poisoned")

	await _table.next_phase(Phases.DAWN)
	await _table.next_phase(Phases.NIGHT)
	await _table.play_night(
		{POISONER: [EMPATH], MONK: [EMPATH], IMP: [MONK], EMPATH: [], DRUNK: []}
	)
	assert_false(_table.player(MONK).alive)
	assert_eq(_marks(teller, MONK), "dead")
	for game: GameScreen in [victim, other]:
		assert_eq(_marks(game, MONK), "")

	await _table.next_phase(Phases.DAWN)
	for game: GameScreen in [teller, victim, other]:
		assert_eq(_marks(game, MONK), "dead")


func test_it_table_03_net_06_someone_drops_or_leaves() -> void:
	await _start()
	var game := _open_window(EMPATH).game
	assert_eq(game.table.token(_table.id(EMPATH)).name_label.theme_type_variation, &"Notice")
	assert_eq(game.table.token(_table.id(MONK)).name_label.theme_type_variation, &"")
	assert_eq(_marks(game, MONK), "")

	# Their own computer forgets the id while they are away
	var id := _table.id(MONK)
	await _table.drop(MONK)
	assert_eq(game.table.token(id).marks, [PlayerMarks.RECONNECTING])
	await _table.bring_back(MONK)
	assert_eq(_marks(game, MONK), "")

	var look := game.table.token(id).figure.look
	_table.sides[MONK].leave_room()
	await _table.until(func() -> bool: return _table.host_room().member_by_id(id) == null)
	await _table.settle()
	assert_eq(game.table.token(id).marks, [PlayerMarks.LEFT])
	assert_eq(game.table.token(id).figure.look, look, "still looks like them")


func test_it_table_04_net_07_only_the_storyteller_sees_roles() -> void:
	await _start()
	var teller := _open_window(HOST).game
	assert_eq(_role(teller, IMP), "Imp")
	var shown := _table.player(DRUNK).shown_role.display_name
	assert_eq(_role(teller, DRUNK), "Drunk (%s)" % shown)
	var late := await _table.join("Late")
	for side: int in [IMP, EMPATH, late]:
		var game := _open_window(side).game
		for player in range(1, ROLE_IDS.size() + 1):
			assert_eq(_role(game, player), "", "side %d" % side)
	assert_eq(_open_window(late).game.status_label.text, "You are watching.")

	await _table.send(HOST, RequestKinds.WAKE_NEXT)
	await _table.act(POISONER, RequestKinds.PICK, {"targets": [_table.id(EMPATH)]})
	assert_string_contains(_marks(teller, EMPATH), "poisoned")


func test_it_table_05_hands_and_the_block() -> void:
	await _start()
	var game := _open_window(EMPATH).game
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.act(MONK, RequestKinds.NOMINATE, {"target": _table.id(IMP)})
	for side: int in [MONK, POISONER, DRUNK]:
		await _table.send(side, RequestKinds.RAISE_HAND)
	assert_eq(_marks(game, MONK), "hand up")
	assert_eq(_marks(game, IMP), "")
	await _table.send(HOST, RequestKinds.NEXT_PHASE)
	assert_eq(_marks(game, MONK), "")
	assert_eq(_marks(game, IMP), "on the block")


func test_it_table_06_choosing_players() -> void:
	await _start()
	await _choose_players(_open_table("player_list", EMPATH))
	await _table.bring_back(IMP)
	await _choose_players(_open_table("player_circle", HOST))


func test_it_table_08_clicking_a_player() -> void:
	await _start()
	for side: int in [EMPATH, HOST]:
		# Its own window, or the click lands on what the tests show
		var viewport: SubViewport = add_child_autofree(SubViewport.new())
		viewport.size = Vector2i(640, 360)
		var window := _open_window(side)
		window.reparent(viewport)
		var game := window.game
		game.card.hide()
		game.table.choose(1, [_table.id(MONK), _table.id(SLAYER)])
		await wait_process_frames(2)
		for player: int in [MONK, SLAYER]:
			await _click(game.table.token(_table.id(player)))
			assert_eq(game.table.selection, [_table.id(player)], "side %d" % side)


func test_it_table_09_the_list_or_the_circle() -> void:
	await _start()
	var late := await _table.join("Late")
	for side: int in [MONK, late]:
		var game := _open_window(side).game
		assert_true(game.table is PlayerList)
		assert_true(game.list.is_visible_in_tree())
		assert_false(game.circle.is_visible_in_tree())
		var row: PlayerRow = game.table.token(_table.id(EMPATH))
		assert_eq(row.seat_label.text, "%d." % EMPATH)
	var teller := _open_window(HOST).game
	assert_true(teller.table is PlayerCircle)
	assert_true(teller.circle.is_visible_in_tree())
	assert_false(teller.list.is_visible_in_tree())


func test_it_table_07_rule_13_phase_and_time() -> void:
	await _start()
	var bar := _open_window(EMPATH).game.phase_bar
	assert_eq([bar.phase_label.text, bar.time_label.text], ["First night", ""])
	await _table.next_phase(Phases.TALKS)
	await wait_process_frames(2)
	assert_eq(bar.phase_label.text, "Day 1: Talks")
	assert_almost_eq(PhaseRow.read(bar.time_label.text), 300.0, 5.0)

	await _table.send(HOST, RequestKinds.PAUSE_TIMER, {"is_paused": true})
	await wait_process_frames(2)
	assert_string_ends_with(bar.time_label.text, "(paused)")
	await _table.send(HOST, RequestKinds.PAUSE_TIMER, {"is_paused": false})
	GameManager.timer.start(0.01)
	GameManager.timer.changed.emit()
	await wait_for_signal(EventBus.time_up, 1.0)
	await _table.send(HOST, RequestKinds.SET_PHASE_SECONDS, {"phase": Phases.TALKS, "seconds": 60})
	await wait_process_frames(2)
	assert_eq(bar.time_label.text, "Time's up")
	assert_eq(bar.phase_label.text, "Day 1: Talks", "the phase goes on")

	await _table.next_phase(Phases.NIGHT)
	await wait_process_frames(2)
	assert_eq([bar.phase_label.text, bar.time_label.text], ["Night 2", ""])


func test_it_table_10_one_short_note_at_most() -> void:
	# Marks, and the note
	for step: Array in [
		[[], ""],
		[[PlayerMarks.DEAD], ""],
		[[PlayerMarks.DEAD, PlayerMarks.NO_VOTE], "no vote"],
		[[PlayerMarks.HAND_UP, PlayerMarks.ON_BLOCK, PlayerMarks.DEAD], "hand up"],
		[[PlayerMarks.RECONNECTING, PlayerMarks.DEAD, PlayerMarks.NO_VOTE], "reconnecting"],
		[
			[PlayerMarks.ON_BLOCK] + STATUSES,
			"on the block, poisoned, protected, master, red herring, ability used"
		],
		[[PlayerMarks.DEAD, Statuses.POISONED], "poisoned"],
	]:
		var marks: Array[StringName] = []
		marks.assign(step[0])
		assert_eq(PlayerMarks.note(marks), step[1], str(step[0]))

	await _start()
	var game := _open_window(EMPATH).game
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.act(MONK, RequestKinds.NOMINATE, {"target": _table.id(IMP)})
	var token := game.table.token(_table.id(MONK))
	assert_false(token.note_label.visible)
	await _table.send(MONK, RequestKinds.RAISE_HAND)
	assert_eq([token.note_label.visible, token.note_label.text], [true, "hand up"])
	await _table.send(MONK, RequestKinds.LOWER_HAND)
	assert_false(token.note_label.visible)


func test_it_table_11_the_dead_look_dead() -> void:
	await _start()
	var game := _open_window(EMPATH).game
	var token := game.table.token(_table.id(MONK))
	assert_false(token.figure.is_dead)
	assert_eq(token.name_label.modulate.a, 1.0)
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.vote(EMPATH, MONK, [IMP, POISONER, EMPATH, DRUNK])
	await _table.next_phase(Phases.DUSK)
	assert_true(token.figure.is_dead)
	assert_eq(token.figure.effect, LookFigure.Effect.GREY)
	assert_lt(token.name_label.modulate.a, 1.0)
	assert_string_contains(token.tooltip_text, "dead")

	# Every character has a picture for it
	for look in Looks.ALL:
		token.figure.look = look
		var frame: AtlasTexture = token.figure.texture
		assert_not_null(frame.atlas, look)


func test_it_table_12_someone_leaves_after_the_game() -> void:
	await _start()
	var game := _open_window(EMPATH).game
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	var id := _table.id(MONK)
	_table.sides[MONK].leave_room()
	await _table.until(func() -> bool: return _table.host_room().member_by_id(id) == null)
	await _table.settle()
	assert_eq(game.table.token(id).marks, [PlayerMarks.LEFT], "nobody has to wait for them")


func test_it_table_13_st_15_the_role_they_started_with() -> void:
	await _start()
	var teller := _open_window(HOST).game
	var player := _open_window(MONK).game
	await _table.next_phase(Phases.NIGHT)
	await _table.play_night({POISONER: [EMPATH], MONK: [EMPATH], IMP: [IMP], EMPATH: [], DRUNK: []})
	assert_eq(_role(teller, POISONER), "Imp", "during the game, what they are now")

	var believed := _table.player(DRUNK).shown_role.display_name
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	await _table.send(HOST, RequestKinds.REVEAL_ROLES)
	for game: GameScreen in [teller, player]:
		assert_eq(_role(game, POISONER), "Poisoner")
		assert_eq(_role(game, IMP), "Imp")
		assert_eq(_role(game, DRUNK), "Drunk (%s)" % believed)


func test_it_card_01_lob_07_role_is_hidden_until_clicked() -> void:
	await _table.open(ROLE_IDS.size())
	var game := _open_window(MONK).game
	await _table.start_game(ROLE_IDS, false)
	assert_false(game.card.visible, "the Storyteller is preparing")
	assert_false(game.role_button.visible)

	await _table.confirm_all()
	assert_true(game.card.visible, "it opens by itself")
	assert_eq(game.card.role_label.text, "You are the Monk")
	assert_eq(game.card.team_label.text, "Townsfolk, good")
	assert_string_contains(game.card.description_label.text, "choose another player")
	game.card.hide_button.pressed.emit()
	assert_false(game.card.visible)

	# Nothing else opens it again
	await _table.next_phase(Phases.TALKS)
	await _table.drop(IMP)
	assert_false(game.card.visible)
	game.role_button.pressed.emit()
	assert_true(game.card.visible)
	game.role_button.pressed.emit()
	assert_false(game.card.visible)


func test_it_card_02_a_new_imp_sees_the_card_again() -> void:
	await _start()
	var game := _open_window(POISONER).game
	assert_eq(game.card.team_label.text, "Minion, evil")
	game.card.hide_button.pressed.emit()
	await _table.next_phase(Phases.NIGHT)
	await _table.play_night({POISONER: [EMPATH], MONK: [EMPATH], IMP: [IMP], EMPATH: [], DRUNK: []})
	assert_true(game.card.visible)
	assert_eq(game.card.role_label.text, "You are the Imp")
	assert_eq(game.card.team_label.text, "Demon, evil")


func test_it_card_03_rule_08_the_drunk_is_never_told() -> void:
	await _start()
	var game := _open_window(DRUNK).game
	var shown := _table.player(DRUNK).shown_role
	assert_eq(game.card.role_label.text, "You are the %s" % shown.display_name)
	assert_eq(game.card.team_label.text, "Townsfolk, good")
	assert_eq(game.card.description_label.text, shown.description)


func test_it_card_04_every_role_is_explained() -> void:
	await _table.open(0)
	var card := _open_window(HOST).game.card
	for role in RoleDef.load_all():
		assert_gt(role.description.length(), 20, role.display_name)
		card.open(role)
		await wait_process_frames(2)
		assert_lte(card.panel.size.y, 200.0, role.display_name)
		assert_lte(card.panel.size.x, 320.0, role.display_name)


func test_it_card_05_the_storyteller_has_none() -> void:
	await _start()
	var game := _open_window(HOST).game
	assert_false(game.card.visible)
	assert_false(game.role_button.visible)
	assert_true(game.storyteller_panel.visible)


func _start() -> void:
	await _table.open(ROLE_IDS.size())
	await _table.start_game(ROLE_IDS)


func _choose_players(table: PlayerTable) -> void:
	table.token(_table.id(MONK)).pressed.emit()
	assert_eq(table.selection, [], "nobody asked for it")

	var allowed := [_table.id(IMP), _table.id(MONK), _table.id(DRUNK)]
	table.choose(2, allowed)
	assert_true(table.token(_table.id(POISONER)).disabled)
	assert_false(table.token(_table.id(MONK)).disabled)
	for side: int in [IMP, MONK]:
		table.token(_table.id(side)).pressed.emit()
	assert_eq(table.selection, [_table.id(IMP), _table.id(MONK)])
	assert_true(table.token(_table.id(IMP)).button_pressed)

	# A third one takes the place of the first
	table.token(_table.id(DRUNK)).pressed.emit()
	assert_eq(table.selection, [_table.id(MONK), _table.id(DRUNK)])
	assert_false(table.token(_table.id(IMP)).button_pressed)
	table.token(_table.id(DRUNK)).pressed.emit()
	assert_eq(table.selection, [_table.id(MONK)], "pressing again lets go")

	# What was chosen stays when something else changes
	await _table.drop(IMP)
	assert_eq(table.selection, [_table.id(MONK)])
	assert_true(table.token(_table.id(MONK)).button_pressed)
	table.stop_choosing()
	assert_eq(table.selection, [])
	assert_false(table.token(_table.id(POISONER)).disabled)


## Clicks the middle of [param control] with the mouse, so anything lying over it is noticed.
func _click(control: Control) -> void:
	for is_down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = is_down
		click.position = control.get_global_rect().get_center()
		click.global_position = click.position
		control.get_viewport().push_input(click, true)
		await wait_process_frames(1)


func _marks(game: GameScreen, side: int) -> String:
	return ", ".join(game.table.token(_table.id(side)).marks.map(PlayerMarks.words))


func _role(game: GameScreen, side: int) -> String:
	return game.table.token(_table.id(side)).role_label.text


## Only the list or the circle, without the panels that use it.
func _open_table(scene: String, side: int) -> PlayerTable:
	var table: PlayerTable = load("res://scenes/ui/game/%s.tscn" % scene).instantiate()
	add_child_autofree(table)
	var network := _table.sides[side]
	var refresh := func() -> void: table.update(network.view, network.room, network.my_id)
	network.view_changed.connect(refresh)
	network.room_changed.connect(refresh)
	refresh.call()
	return table


func _open_window(side: int) -> Main:
	var window: Main = MAIN.instantiate()
	window.network = _table.sides[side]
	window.settings = Settings.new(_path)
	return add_child_autofree(window)


## What the host sends to the Storyteller when everything is happening to everyone at once.
func _crowd(room: Room, count: int) -> Dictionary:
	room.members.resize(1)
	var players := []
	var pages := []
	for i in count:
		var id := StringName("guest%d" % i)
		var guest := Member.new(id, "Wwwwwwwwwwwwwwwwww%02d" % i)
		guest.look = Looks.ALL[i]
		guest.is_online = false
		room.members.append(guest)
		(
			players
			. append(
				{
					"id": id,
					"name": guest.display_name,
					"alive": false,
					"departed": false,
					"has_ghost_vote": false,
					"role": &"",
				}
			)
		)
		(
			pages
			. append(
				{
					"player": id,
					"role_id": Roles.DRUNK,
					"believed_id": Roles.FORTUNE_TELLER,
					"alive": false,
					"statuses": STATUSES,
				}
			)
		)
	var vote := {"nominee": &"guest1", "nominator": &"guest2", "hands": [&"guest0"]}
	return {"players": players, "grimoire": pages, "on_block": &"guest0", "vote": vote}


func _revealed(state: Dictionary) -> Dictionary:
	var out := _without(state, "grimoire").duplicate(true)
	for player: Dictionary in out["players"]:
		player["role"] = Roles.FORTUNE_TELLER
	return out


func _without(state: Dictionary, key: String) -> Dictionary:
	var out := state.duplicate()
	out.erase(key)
	return out


func _assert_no_overlap(table: PlayerTable, count: int) -> void:
	var rects: Array[Rect2] = []
	for token in table.tokens():
		rects.append(token.get_rect())
	assert_eq(rects.size(), count)
	for i in rects.size():
		var inside := Rect2(Vector2.ZERO, table.size).encloses(rects[i])
		if not inside:
			fail_test("%d players: %d sticks out" % [count, i])
		for text: Control in table.tokens()[i].find_children("*", "Control", true, false):
			if not table.tokens()[i].get_global_rect().encloses(text.get_global_rect()):
				fail_test("%d players: %s of %d is too long" % [count, text.name, i])
		for j in i:
			if rects[i].intersects(rects[j]):
				fail_test("%d players: %d and %d overlap" % [count, j, i])
