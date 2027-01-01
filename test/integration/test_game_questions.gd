# gdlint:disable=max-public-methods
extends GutTest
## IT-ASK-UI and IT-WORD: every question the Storyteller can get, answered on their screen, and the
## sentences for it. Side 0 is the host and the Storyteller.

const HOST := OnlineTable.HOST
const MAIN := preload("res://scenes/main.tscn")
## Side 1 is the Imp, 2 the Poisoner, 3 the Monk, and 4 whoever is tested.
const OTHERS := [Roles.MAYOR, Roles.SLAYER, Roles.VIRGIN]

var _table: OnlineTable
var _window: Main
var _roles := []
var _path := "user://test_questions_%d.cfg" % OS.get_process_id()


func before_each() -> void:
	_table = add_child_autofree(OnlineTable.new())


func after_each() -> void:
	await _table.close()
	DirAccess.remove_absolute(_path)


func test_it_ask_ui_01_healthy_info_is_one_tap() -> void:
	await _start(Roles.CHEF)
	await _wake(4)
	var panel := _panel()
	assert_eq(panel.question_label.text, "P4 (Chef) will read:")
	assert_eq(panel.preview.text, "There is 1 pair of evil players next to each other.")
	assert_eq(_lists(), 0, "nothing to choose")
	assert_false(panel.hint.visible)
	assert_eq(panel.confirm_button.text, "Tell P4")
	await _confirm()
	assert_eq(_told(4)["count"], 1)


func test_it_ask_ui_02_rule_61_a_number() -> void:
	await _start(Roles.EMPATH, 4)
	await _wake(4)
	var panel := _panel()
	assert_eq(panel.lists[0].item_count, 3)
	assert_eq(panel.hint.text, "This is true.")
	assert_eq(panel.preview.text, "P3 and P5: None of them is evil.")
	_pick(0, 2)
	assert_eq(panel.hint.text, "This isn't true.")
	assert_eq(panel.preview.text, "P3 and P5: 2 of them are evil.")
	await _confirm()
	assert_eq(_told(4)["count"], 2)


func test_it_ask_ui_03_rule_61_yes_or_no() -> void:
	await _start(Roles.FORTUNE_TELLER, 4)
	await _wake(4)
	await _table.send(4, RequestKinds.PICK, {"targets": [_table.id(1), _table.id(4)]})
	var panel := _panel()
	assert_eq(panel.action_label.text, "P4 chose P1 and P4.")
	assert_eq(panel.preview.text, "Is the Demon one of P1 and you? Yes.")
	_pick(0, 1)
	assert_eq(panel.preview.text, "Is the Demon one of P1 and you? No.")
	assert_eq(panel.hint.text, "This isn't true.")
	await _confirm()
	assert_false(_told(4)["yes"])


func test_it_ask_ui_04_rule_61_a_role() -> void:
	await _start(Roles.RAVENKEEPER)
	await _table.next_phase(Phases.NIGHT)
	await _wake(2)
	await _act(2, [4])
	await _wake(1)
	await _act(1, [4])
	await _wake(4)
	await _table.send(4, RequestKinds.PICK, {"targets": [_table.id(1)]})
	var panel := _panel()
	assert_eq(panel.preview.text, "P1 is the Imp.")
	var texts := range(panel.lists[0].item_count).map(panel.lists[0].get_item_text)
	assert_false(texts.has("Ravenkeeper"), "it would give the poison away")
	_pick(0, texts.find("Saint"))
	assert_eq(panel.preview.text, "P1 is the Saint.")
	await _confirm()
	assert_eq(_told(4)["reveal_id"], Roles.SAINT)


func test_it_ask_ui_16_rule_08_drunk_who_picks_themself() -> void:
	await _open([Roles.IMP, Roles.POISONER, Roles.MONK, Roles.DRUNK, Roles.SLAYER, Roles.VIRGIN])
	await _table.start_game(_roles, false)
	assert_eq(await _table.confirm(Roles.RAVENKEEPER), RefuseReasons.NONE)
	await _table.next_phase(Phases.NIGHT)
	await _wake(1)
	await _act(1, [4])
	await _wake(4)
	await _table.send(4, RequestKinds.PICK, {"targets": [_table.id(4)]})
	assert_eq(_panel().preview.text, "You are the Ravenkeeper.")
	assert_eq(_lists(), 0)
	assert_false(_panel().hint.visible, "it isn't true, but there is nothing else to say")
	await _confirm()
	assert_eq(_told(4)["reveal_id"], Roles.RAVENKEEPER)
	assert_false(var_to_str(_table.seen[4]).contains(Roles.DRUNK))


func test_it_ask_ui_05_st_11_one_of_two_players() -> void:
	await _start(Roles.WASHERWOMAN)
	await _wake(4)
	var panel := _panel()
	assert_eq(panel.lists[0].item_count, 4, "only roles in play")
	assert_eq(_table_of_teller().selection.size(), 2)
	var before := panel.preview.text
	_pick(0, 1)
	assert_ne(panel.preview.text, before)
	assert_false(panel.confirm_button.disabled, "it suggests players who fit")

	# Too few players, then two who don't fit
	var fits := _table_of_teller().selection[0]
	assert_eq(_table_of_teller().selection[1], _table.id(1))
	_click(fits)
	assert_true(panel.confirm_button.disabled)
	assert_eq(panel.hint.text, "Click 2 players.")
	_click(_table.id(2))
	assert_true(panel.confirm_button.disabled)
	assert_string_contains(panel.hint.text, "Exactly one of them")
	assert_false(panel.preview.visible)
	_click(fits)
	assert_false(panel.confirm_button.disabled)
	await _confirm()
	var told := _told(4)
	assert_eq(told["among"].size(), 2)
	assert_true(told["among"].has(fits) and told["among"].has(_table.id(2)))


func test_it_ask_ui_06_rule_61_one_of_two_players_as_a_lie() -> void:
	await _start(Roles.LIBRARIAN, 4)
	await _wake(4)
	var panel := _panel()
	var last := panel.lists[0].item_count - 1
	assert_eq(panel.lists[0].get_item_text(last), Wording.NONE_IN_PLAY)
	assert_eq(panel.lists[0].selected, last, "nobody is an Outsider")
	assert_eq(panel.preview.text, "No Outsider is in play.")
	assert_eq(panel.hint.text, "This is true.")
	assert_eq(_table_of_teller().selection, [], "nobody to click")
	_pick(0, 0)
	assert_eq(panel.hint.text, "This isn't true.")
	assert_eq(_table_of_teller().selection.size(), 2)
	await _confirm()
	assert_eq([_told(4)["kind"], _told(4)["among"].size()], [InfoKinds.ONE_OF, 2])


func test_it_ask_ui_07_nobody_in_play_is_the_truth() -> void:
	var roles := [Roles.IMP, Roles.POISONER, Roles.CHEF, Roles.LIBRARIAN, Roles.SLAYER]
	await _start_with(roles)
	await _wake(4)
	assert_eq(_panel().preview.text, "No Outsider is in play.")
	assert_eq(_lists(), 0)
	await _confirm()
	assert_eq(_told(4)["count"], 0)


func test_it_ask_ui_08_rule_10_the_demons_bluffs() -> void:
	await _open(
		[Roles.IMP, Roles.POISONER] + [Roles.CHEF, Roles.EMPATH, Roles.MONK] + OTHERS.slice(1)
	)
	await _table.start_game(_roles, false)
	var panel := _panel()
	assert_eq(_lists(), 3)
	assert_false(panel.back_button.visible, "the game can't start without an answer")
	assert_string_starts_with(panel.preview.text, "Your Minion is P2. Not in play: ")
	_pick(1, panel.lists[0].selected)
	assert_true(panel.confirm_button.disabled)
	assert_eq(panel.hint.text, "Choose 3 different roles.")
	_pick(1, 9)
	assert_false(panel.confirm_button.disabled)
	var chosen := panel.lists[1].get_item_text(9)
	await _confirm()
	assert_true(_told(1)["bluffs"].map(Wording.role_name).has(chosen))
	assert_eq(_table.view(1).phase(), Phases.FIRST_NIGHT)


func test_it_ask_ui_09_the_choices_before_the_first_night() -> void:
	await _open([Roles.IMP, Roles.BARON, Roles.DRUNK, Roles.FORTUNE_TELLER, Roles.SAINT])
	await _table.start_game(_roles, false)
	var panel := _panel()
	assert_eq(panel.question_label.text, "P3 is the Drunk. Which role do they think they have?")
	_pick(0, 2)
	var shown := panel.lists[0].get_item_text(2)
	await _confirm()
	assert_eq(
		panel.question_label.text, "P4 is the Fortune Teller. Who looks like the Demon to them?"
	)
	assert_eq(_lists(), 0, "players are clicked")
	_click(_table.id(5))
	assert_true(_table_of_teller().token(_table.id(1)).disabled, "only good players")
	await _confirm()
	assert_eq(_table.player(3).shown_role.display_name, shown)
	assert_true(_table.player(5).has_status(Statuses.RED_HERRING))


func test_it_ask_ui_10_rule_63_how_someone_registers() -> void:
	await _open([Roles.IMP, Roles.POISONER, Roles.EMPATH, Roles.RECLUSE, Roles.SLAYER, Roles.CHEF])
	await _table.start_game(_roles)
	await _wake(3)
	var panel := _panel()
	assert_eq(
		panel.question_label.text,
		"Which role does P4 (Recluse) look like to P3 (Empath)? They look for evil."
	)
	_pick(0, 1)
	await _confirm()
	assert_eq(panel.preview.text, "P2 and P4: 2 of them are evil.")
	await _confirm()
	assert_eq(_told(3)["count"], 2)


func test_it_ask_ui_11_rule_61_the_spys_grimoire() -> void:
	await _open(
		(
			[Roles.IMP, Roles.POISONER, Roles.SPY, Roles.CHEF, Roles.MONK]
			+ [Roles.EMPATH, Roles.SLAYER, Roles.VIRGIN, Roles.MAYOR, Roles.SOLDIER]
		)
	)
	await _table.start_game(_roles)
	await _wake(2)
	await _act(2, [3])
	await _wake(3)
	var panel := _panel()
	assert_eq(panel.hint.text, "This is true.")
	assert_true(_table_of_teller().token(_table.id(3)).disabled, "they know their own role")
	_click(_table.id(1))
	assert_eq(panel.lists[0].get_item_text(panel.lists[0].selected), "Imp")
	var saint := range(panel.lists[0].item_count).map(panel.lists[0].get_item_text).find("Saint")
	_pick(0, saint)
	assert_string_ends_with(panel.preview.text, "P1 as the Saint.")
	assert_eq(panel.hint.text, "This isn't true.")
	_click(_table.id(4))
	assert_eq(panel.lists[0].get_item_text(panel.lists[0].selected), "Chef")
	await _confirm()
	assert_eq(_told(3)["entries"][0]["role_id"], Roles.SAINT)
	assert_eq(_told(3)["entries"][3]["role_id"], Roles.CHEF)


func test_it_ask_ui_12_attacks() -> void:
	await _open([Roles.IMP, Roles.POISONER, Roles.MAYOR, Roles.CHEF, Roles.EMPATH, Roles.SAINT])
	await _table.start_game(_roles)
	await _table.next_phase(Phases.NIGHT)
	await _wake(1)
	await _table.send(1, RequestKinds.PICK, {"targets": [_table.id(3)]})
	var panel := _panel()
	assert_eq(panel.question_label.text, "P3, the Mayor, is attacked. Who dies instead?")
	_click(_table.id(4))
	await _confirm()
	assert_false(_table.player(4).alive)
	assert_true(_table.player(3).alive)

	await _table.next_phase(Phases.DAWN)
	await _table.next_phase(Phases.NIGHT)
	await _wake(1)
	await _table.send(1, RequestKinds.PICK, {"targets": [_table.id(1)]})
	# The only Minion is the new Imp, so nothing has to be chosen
	assert_eq(panel.question_label.text, "Is that all right?")
	assert_eq(panel.confirm_button.text, "Allow it")
	assert_false(panel.preview.visible)
	await _confirm()
	assert_eq(_table.player(2).role.id, Roles.IMP)


func test_it_ask_ui_13_st_12_the_end_of_the_game() -> void:
	await _open([Roles.IMP, Roles.BARON, Roles.CHEF, Roles.SAINT, Roles.RECLUSE])
	await _table.start_game(_roles)
	for target: int in [3, 4]:
		await _table.next_phase(Phases.DAWN)
		await _table.next_phase(Phases.NIGHT)
		await _wake(1)
		await _act(1, [target])
	await _table.next_phase(Phases.DAWN)
	await _table.next_phase(Phases.NIGHT)
	await _wake(1)
	await _table.send(1, RequestKinds.PICK, {"targets": [_table.id(5)]})
	assert_eq(_panel().question_label.text, "This ends the game: evil wins.")
	await _confirm()
	assert_eq(_table.view(3).winner(), Winners.EVIL)


func test_it_ask_ui_14_changes_stay_while_others_come_and_go() -> void:
	await _start(Roles.EMPATH, 4)
	await _wake(4)
	_pick(0, 2)
	await _table.drop(6)
	await _table.bring_back(6)
	assert_eq(_panel().lists[0].selected, 2)
	await _confirm()
	assert_eq(_told(4)["count"], 2)


func test_it_ask_ui_15_a_double_click_answers_one_question() -> void:
	await _open(
		[
			Roles.IMP,
			Roles.POISONER,
			Roles.DRUNK,
			Roles.FORTUNE_TELLER,
			Roles.MONK,
			Roles.EMPATH,
		]
	)
	await _table.start_game(_roles, false)
	assert_eq(_table.view(HOST).question()["reason"], ChoiceReasons.DRUNK_FAKE_ROLE)
	var viewport: SubViewport = add_child_autofree(SubViewport.new())
	await GameWindows.double_click(viewport, _window, _panel().confirm_button)
	assert_eq(_table.view(HOST).question().get("reason", &""), ChoiceReasons.RED_HERRING)
	assert_true(_panel().visible, "they haven't read this one yet")


func test_it_word_01_every_info() -> void:
	var view := _view_of(["Ana", "Ben", "Cy"])
	var evil := {"reveal_id": &"EVIL"}
	var demon := {"reveal_id": Teams.get_id(Teams.Kind.DEMON)}
	var outsider := {"reveal_id": Teams.get_id(Teams.Kind.OUTSIDER)}
	var townsfolk := {"reveal_id": Teams.get_id(Teams.Kind.TOWNSFOLK)}
	var chef := {"reveal_id": Roles.CHEF}
	for step: Array in [
		[
			InfoKinds.COUNT,
			evil,
			{"count": 0, "among": [0, 1]},
			"Ana and Ben: None of them is evil."
		],
		[InfoKinds.COUNT, evil, {"count": 1, "among": [0, 1]}, "Ana and Ben: 1 of them is evil."],
		[InfoKinds.COUNT, evil, {"count": 2, "among": [0, 1]}, "Ana and Ben: 2 of them are evil."],
		[InfoKinds.COUNT, outsider, {"count": 0, "among": []}, "No Outsider is in play."],
		[InfoKinds.COUNT, townsfolk, {"count": 0, "among": []}, "No other Townsfolk is in play."],
		[InfoKinds.PAIR, evil, {"count": 0}, "No evil players sit next to each other."],
		[InfoKinds.PAIR, evil, {"count": 1}, "There is 1 pair of evil players next to each other."],
		[
			InfoKinds.PAIR,
			evil,
			{"count": 2},
			"There are 2 pairs of evil players next to each other."
		],
		[InfoKinds.IDENTITY, chef, {"subject": &"p1"}, "Ben is the Chef."],
		[InfoKinds.IDENTITY, chef, {"subject": &"p2"}, "You are the Chef."],
		[InfoKinds.ONE_OF, chef, {"among": [0, 1]}, "Ana or Ben is the Chef."],
		[
			InfoKinds.YES_NO,
			demon,
			{"among": [0, 2], "yes": true},
			"Is the Demon one of Ana and you? Yes."
		],
		[
			InfoKinds.YES_NO,
			demon,
			{"among": [0, 1], "yes": false},
			"Is the Demon one of Ana and Ben? No."
		],
		[
			InfoKinds.EVIL,
			{},
			{"demon": &"p2", "minions": [&"p0", &"p1"], "bluffs": [Roles.CHEF, Roles.MONK]},
			"Your Minions are Ana and Ben. Not in play: Chef and Monk."
		],
		[
			InfoKinds.EVIL,
			{},
			{"demon": &"p0", "minions": [&"p1"], "bluffs": []},
			"The Demon is Ana. You are a Minion together with Ben."
		],
		[InfoKinds.EVIL, {}, {"demon": &"p0", "minions": [], "bluffs": []}, "The Demon is Ana."],
		[
			InfoKinds.EVIL,
			{},
			{"demon": &"p2", "minions": [], "bluffs": [Roles.CHEF, Roles.MONK]},
			"You have no Minions. Not in play: Chef and Monk."
		],
	]:
		var told := {"kind": step[0], "receiver": &"p2"}
		told.merge(step[1])
		told.merge(step[2])
		if told.has("among"):
			told["among"] = told["among"].map(func(i: int) -> StringName: return "p%d" % i)
		assert_eq(Wording.info(told, view), step[3])


func test_it_word_02_every_role_that_picks() -> void:
	for role in RoleDef.load_all():
		var ability: Ability = role.ability
		var picks_at_night := ability.target_count() > 0 and not ability.acts_by_day()
		assert_eq(Wording.PICKS.has(role.id), picks_at_night, role.display_name)


func test_it_word_03_every_choice() -> void:
	var view := _view_of(["Ana", "Ben", "Cy"])
	var reasons: Dictionary = (ChoiceReasons as GDScript).get_script_constant_map()
	assert_gt(reasons.size(), 5)
	for reason: StringName in reasons.values():
		var asked := {
			"reason": reason,
			"about": &"p0",
			"viewer": &"p1",
			"looking_for": Teams.get_id(Teams.Kind.MINION),
			"beside": &"p2"
		}
		var text := Wording.question(asked, view)
		assert_string_contains(text, "Ana", reason)
		assert_false(text.contains("_"), text)
	for phase: StringName in (Phases as GDScript).get_script_constant_map().values().filter(
		func(v: Variant) -> bool: return v is StringName
	):
		var has_next: bool = phase != Phases.SETUP and phase != Phases.GAME_OVER
		assert_eq(Wording.NEXT_STEPS.has(phase), has_next, phase)


## Seven players. Side 4 has [param role_id]. With [param poisoned], the Poisoner picks that side.
func _start(role_id: StringName, poisoned := 0) -> void:
	await _start_with([Roles.IMP, Roles.POISONER, Roles.MONK, role_id] + OTHERS, poisoned)


func _start_with(role_ids: Array, poisoned := 0) -> void:
	await _open(role_ids)
	await _table.start_game(_roles)
	if poisoned > 0:
		await _wake(2)
		await _act(2, [poisoned])


func _open(role_ids: Array) -> void:
	_roles = role_ids
	await _table.open(role_ids.size())
	_window = MAIN.instantiate()
	_window.network = _table.sides[HOST]
	_window.settings = Settings.new(_path)
	add_child_autofree(_window)


## Lets everyone before [param side] have an empty turn, and wakes them.
func _wake(side: int) -> void:
	var teller := _window.game.storyteller_panel
	while _table.view(HOST).awake().get("player", &"") != _table.id(side):
		if teller.question.visible:
			await _confirm()
		elif not _table.view(HOST).awake().is_empty():
			await _table.send(HOST, RequestKinds.WAKE_NEXT)
			if _table.view(HOST).awake().get("pick_count", 1) == 0:
				await _table.send(HOST, RequestKinds.GIVE_INFO)
		else:
			assert_false(_table.view(HOST).to_wake().is_empty(), "they never wake")
			if _table.view(HOST).to_wake().is_empty():
				return
			teller.next_button.pressed.emit()
			await _table.settle()


func _act(side: int, targets: Array) -> void:
	await _table.act(side, RequestKinds.PICK, {"targets": targets.map(_table.id)})


func _confirm() -> void:
	_panel().confirm_button.pressed.emit()
	await _table.settle()


func _pick(list: int, index: int) -> void:
	_panel().lists[list].select(index)
	_panel().lists[list].item_selected.emit(index)


func _click(id: StringName) -> void:
	_table_of_teller().token(id).pressed.emit()


func _panel() -> QuestionPanel:
	return _window.game.storyteller_panel.question


func _table_of_teller() -> PlayerTable:
	return _window.game.circle


## How many lists there are to choose from.
func _lists() -> int:
	return _panel().lists.filter(func(l: OptionButton) -> bool: return l.visible).size()


## What [param side] was told last.
func _told(side: int) -> Dictionary:
	var told := _table.view(side).log_entries.filter(
		func(e: LogEntry) -> bool:
			return e.kind == LogKinds.TOLD and e.data["info"]["receiver"] == _table.id(side)
	)
	return told.back().data["info"] if not told.is_empty() else {}


func _view_of(names: Array) -> GameView:
	var players := range(names.size()).map(
		func(i: int) -> Dictionary: return {"id": StringName("p%d" % i), "name": names[i]}
	)
	var view := GameView.new()
	view.apply({"state": {"players": players}})
	return view
