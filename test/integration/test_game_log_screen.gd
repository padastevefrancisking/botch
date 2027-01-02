extends GutTest
## IT-LOG-UI: what each person reads in the log on their screen (ST-10). Side 0 is the host and the
## Storyteller.

const HOST := OnlineTable.HOST
const IMP := 1
const POISONER := 2
const EMPATH := 3
const SLAYER := 4
const DRUNK := 5
const MONK := 6
const ROLE_IDS := [Roles.IMP, Roles.POISONER, Roles.EMPATH, Roles.SLAYER, Roles.DRUNK, Roles.MONK]

var _table: OnlineTable
var _play: GameWindows


func before_each() -> void:
	_table = add_child_autofree(OnlineTable.new())
	_play = add_child_autofree(GameWindows.new())
	_play.table = _table


func after_each() -> void:
	await _table.close()


func test_it_log_ui_01_st_10_net_07_everyone_reads_their_own_log() -> void:
	await _start([EMPATH, SLAYER])
	await _table.play_night({POISONER: [SLAYER]})
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.vote(IMP, SLAYER, [IMP, EMPATH])
	await _table.vote(SLAYER, IMP, [])
	await _table.send(HOST, RequestKinds.ANNOUNCE, {"announcement": Announcements.GO_HOME})
	await _table.act(
		HOST, RequestKinds.CLAIM, {"player": _table.id(DRUNK), "target": _table.id(IMP)}
	)
	var day := [
		"Day 1",
		"Nobody died last night.",
		"P1 nominated P4.",
		"P4 got 2 votes: P1 and P3.",
		"P4 nominated P1.",
		"P1 got no votes.",
		"Storyteller: Time to go home",
		"P5 claimed to be the Slayer and shot P1. The Storyteller did it for them.",
	]
	assert_eq(_lines(SLAYER), ["First night"] + day)
	assert_eq(_lines(EMPATH), ["First night", "P2 and P4: 1 of them is evil."] + day)

	var known := _lines(HOST)
	assert_string_starts_with(known[0], "The Drunk thinks they are the ")
	var pages := "P1: Imp\nP2: Poisoner\nP3: Empath\nP4: Slayer\nP5: Drunk ("
	assert_true(known.any(func(line: String) -> bool: return line.begins_with(pages)))
	assert_has(known, "P2 chose P4.")
	assert_has(known, 'P3 read: "P2 and P4: 1 of them is evil."')
	assert_eq(known.slice(-day.size()), day)

	# Theirs stands out, and so does what only the Storyteller knows
	var looks := LogWording.lines(_table.view(EMPATH), _table.id(EMPATH))
	assert_eq(looks[0]["look"], LogWording.PART)
	assert_eq(looks[1]["look"], LogWording.MINE)
	assert_eq(looks[3]["look"], LogWording.PLAIN)
	looks = LogWording.lines(_table.view(HOST), _table.id(HOST))
	assert_eq(looks[0]["look"], LogWording.SECRET)
	var read := known.find('P3 read: "P2 and P4: 1 of them is evil."')
	assert_eq(looks[read]["look"], LogWording.SECRET, "not the Storyteller's own")

	# Only the headings have another font
	var text := _play.game(EMPATH).log_panel.text
	_play.game(EMPATH).log_panel.open()
	await wait_process_frames(2)
	var heights := range(1, 5).map(
		func(i: int) -> float: return text.get_line_offset(i + 1) - text.get_line_offset(i)
	)
	assert_eq(heights[0], heights[2], "what we learned is as tall as the rest")
	assert_gt(heights[1], heights[2], "Day 1")


func test_it_log_ui_09_rule_25_a_tie_that_clears_the_block() -> void:
	await _start([EMPATH])
	await _table.vote(IMP, SLAYER, [IMP, EMPATH, MONK])
	await _table.vote(SLAYER, IMP, [SLAYER, EMPATH, MONK])
	for side: int in [EMPATH, HOST]:
		var line := "P1 got 3 votes: P3, P4 and P6. A tie with P4, so nobody is on the block."
		assert_eq(_lines(side)[-1], line)


func test_it_log_ui_02_st_10_the_whole_log_after_the_game() -> void:
	await _start([EMPATH])
	await _table.play_night({POISONER: [SLAYER]})
	await _table.next_phase(Phases.NIGHT)
	await _table.play_night({POISONER: [EMPATH], MONK: [SLAYER], IMP: [SLAYER]})
	await _table.next_phase(Phases.DAWN)
	assert_eq(_lines(EMPATH).slice(-2), ["Day 2", "Nobody died last night."])
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	assert_eq(_lines(EMPATH).slice(-2), ["The Storyteller ended the game.", "Evil wins"])
	assert_does_not_have(_lines(EMPATH), "P1 chose P4.")

	await _table.send(HOST, RequestKinds.REVEAL_ROLES)
	var known := _lines(EMPATH)
	for line: String in [
		"P1 chose P4.", "The Demon attacked P4, who survived.", "P6 chose P4.", "P5 was the Drunk."
	]:
		assert_has(known, line)
	assert_eq(known.size(), _lines(HOST).size(), "the same as the Storyteller")


func test_it_log_ui_03_st_10_every_entry_has_a_sentence() -> void:
	await _start([])
	var me := _table.id(EMPATH)
	var other := _table.id(IMP)
	var info := {
		"kind": InfoKinds.IDENTITY, "receiver": other, "subject": me, "reveal_id": Roles.EMPATH
	}
	var data := {
		"phase": Phases.NIGHT,
		"night": 2,
		"player": other,
		"nominator": me,
		"voters": [me],
		"count": 1,
		"cause": DeathCauses.SLAYER,
		"players": [other],
		"target": me,
		"announcement": Announcements.QUIET,
		"winner": Winners.GOOD,
		"role": Roles.IMP,
		"entries": [],
		"targets": [me],
		"reason": ChoiceReasons.RED_HERRING,
		"choice": me,
		"info": info,
		"kind": RequestKinds.NEXT_PHASE,
	}
	var kinds := (LogKinds as Script).get_script_constant_map().values()
	assert_gt(kinds.size(), 15)
	for kind: StringName in kinds:
		var is_secret := (
			kind
			in [
				LogKinds.GRIMOIRE,
				LogKinds.PICKED,
				LogKinds.ATTACK_BLOCKED,
				LogKinds.CHOSEN,
				LogKinds.TOLD,
				LogKinds.UNDONE,
			]
		)
		if kind == LogKinds.GRIMOIRE:
			data["entries"] = _table.view(HOST).grimoire()
		else:
			data["entries"] = []
		_assert_readable(LogEntry.new(kind, data, not is_secret), kind)
	for reason: StringName in (ChoiceReasons as Script).get_script_constant_map().values():
		for choice: StringName in [me, Roles.CHEF]:
			var chosen := {"reason": reason, "choice": choice}
			_assert_readable(LogEntry.new(LogKinds.CHOSEN, chosen, false), reason)
	for kind in Announcements.ALL:
		_assert_readable(LogEntry.new(LogKinds.ANNOUNCED, {"announcement": kind}, true), kind)

	var same := {"reason": ChoiceReasons.SPY_MISREGISTER, "choice": Roles.SPY}
	var unchanged := LogEntry.new(LogKinds.CHOSEN, same, false)
	assert_eq(LogWording.of(unchanged, _table.view(HOST), me), "", "the Spy looked like the Spy")

	# A death at night only says who, and an execution is already in there
	var died := {"player": other, "cause": DeathCauses.DEMON}
	var view := _table.view(HOST)
	assert_eq(LogWording.of(LogEntry.new(LogKinds.DIED, died, false), view, me), "P1 died.")
	died["cause"] = DeathCauses.EXECUTION
	assert_eq(LogWording.of(LogEntry.new(LogKinds.DIED, died, true), view, me), "")


func test_it_log_ui_04_st_13_steps_that_were_taken_back() -> void:
	await _start([EMPATH])
	await _table.play_night({POISONER: [SLAYER]})
	await _table.next_phase(Phases.TALKS)
	await _table.act(MONK, RequestKinds.CLAIM, {"target": _table.id(IMP)})
	await _table.send(HOST, RequestKinds.UNDO)
	assert_eq(_lines(EMPATH).back(), "The Storyteller took back the last step.")
	assert_eq(_lines(HOST).back(), "Taken back: P6 claimed to be the Slayer and shot P1.")
	assert_does_not_have(_lines(HOST), "The Storyteller took back the last step.", "once is enough")
	await _table.send(HOST, RequestKinds.NEXT_PHASE)
	await _table.send(HOST, RequestKinds.UNDO)
	assert_eq(_lines(HOST).back(), "Taken back: starting the discussion.")


func test_it_log_ui_05_reading_while_the_game_goes_on() -> void:
	await _table.open(5)
	await _table.join("[b]Zoe")
	await _table.start_game(ROLE_IDS)
	_play.open(HOST)
	var game := _play.open(EMPATH)
	var log_panel := game.log_panel
	await _table.play_night({POISONER: [SLAYER]})
	await _table.next_phase(Phases.TALKS)
	await _table.act(MONK, RequestKinds.CLAIM, {"target": _table.id(IMP)})
	assert_string_contains(log_panel.text.get_parsed_text(), "[b]Zoe claimed to be the Slayer")

	for i in 30:
		await _table.send(HOST, RequestKinds.ANNOUNCE, {"announcement": Announcements.QUIET})
	await _play.press(game.log_button)
	await wait_process_frames(3)
	var bar := log_panel.text.get_v_scroll_bar()
	assert_gt(bar.max_value, bar.page)
	assert_almost_eq(bar.value + bar.page, bar.max_value, 1.0, "it opens at the newest")
	await _table.send(HOST, RequestKinds.ANNOUNCE, {"announcement": Announcements.BREAK})
	await wait_process_frames(3)
	assert_almost_eq(bar.value + bar.page, bar.max_value, 1.0, "and follows")
	bar.value = 20.0
	await _table.send(HOST, RequestKinds.ANNOUNCE, {"announcement": Announcements.QUIET})
	await wait_process_frames(3)
	assert_almost_eq(bar.value, 20.0, 1.0, "unless we read something older")


func test_it_log_ui_06_it_closes_when_we_are_needed() -> void:
	await _start([POISONER, SLAYER])
	for side: int in [POISONER, SLAYER]:
		await _play.press(_play.game(side).log_button)
	await _table.send(HOST, RequestKinds.WAKE_NEXT)
	assert_false(_play.game(POISONER).log_panel.visible, "they have to choose")
	assert_true(_play.game(SLAYER).log_panel.visible, "nobody else notices")
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.act(MONK, RequestKinds.NOMINATE, {"target": _table.id(IMP)})
	assert_false(_play.game(SLAYER).log_panel.visible)

	# Nothing of this game is left in the next one
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	await _table.send(HOST, RequestKinds.BACK_TO_LOBBY)
	await _table.start_game(ROLE_IDS)
	assert_eq(_play.game(SLAYER).log_panel.text.get_parsed_text(), "First night")


func test_it_log_ui_07_st_11_it_closes_for_a_question() -> void:
	await _start([POISONER])
	await _table.send(HOST, RequestKinds.WAKE_NEXT)
	var teller := _play.game(HOST)
	var player := _play.game(POISONER)
	await _play.press(teller.log_button)
	await _table.send(POISONER, RequestKinds.PICK, {"targets": [_table.id(IMP)]})
	assert_false(teller.log_panel.visible, "the Storyteller has to answer")
	assert_true(teller.storyteller_panel.question.is_visible_in_tree())

	# It may be opened again, and stays until the next question
	await _play.press(teller.log_button)
	await _table.send(HOST, RequestKinds.SET_NOTE, {"player": _table.id(IMP), "text": "hello"})
	assert_true(teller.log_panel.visible)

	# The player reads it while they wait, and then has to choose again
	await _play.press(player.log_button)
	assert_true(player.log_panel.visible)
	await _table.send_back()
	assert_false(player.log_panel.visible)
	await _table.send(POISONER, RequestKinds.PICK, {"targets": [_table.id(IMP)]})
	assert_false(teller.log_panel.visible, "a new question")


func test_it_log_ui_08_it_stays_for_whoever_cannot_vote() -> void:
	await _start([SLAYER])
	var spectator := await _table.join("Watcher")
	_play.open(spectator)
	await _table.next_phase(Phases.NOMINATIONS)
	for side: int in [SLAYER, spectator]:
		await _play.press(_play.game(side).log_button)
	await _table.act(MONK, RequestKinds.NOMINATE, {"target": _table.id(IMP)})
	assert_false(_play.game(SLAYER).log_panel.visible)
	assert_true(_play.game(spectator).log_panel.visible, "they have nothing to do")


## Six players. The Poisoner may pick right away.
func _start(sides: Array) -> void:
	await _table.open(ROLE_IDS.size())
	await _table.start_game(ROLE_IDS)
	_play.open(HOST)
	for side: int in sides:
		_play.open(side)


func _lines(side: int) -> Array:
	return LogWording.lines(_table.view(side), _table.id(side)).map(
		func(line: Dictionary) -> String: return line["text"]
	)


## Checks what the Storyteller and a player would read.
func _assert_readable(entry: LogEntry, about: String) -> void:
	for side: int in [HOST, IMP]:
		var text := LogWording.of(entry, _table.view(HOST), _table.id(side))
		assert_ne(text, "", about)
		for sign_of_id: String in ["_", "{", "%", "someone", _table.id(IMP)]:
			assert_false(text.contains(sign_of_id), "%s: %s" % [about, text])


func test_it_log_ui_10_rule_40_the_nominee_left_during_the_vote() -> void:
	await _start([EMPATH])
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.act(IMP, RequestKinds.NOMINATE, {"target": _table.id(SLAYER)})
	await _table.send(EMPATH, RequestKinds.RAISE_HAND)
	var slayer := _table.id(SLAYER)
	_table.sides[SLAYER].leave_room()
	await _table.until(func() -> bool: return GameManager.player_by_id(slayer).departed)
	await _table.settle()
	var line := "P4 left, so the vote about them doesn't count."
	assert_eq(DayWording.of(_table.view(EMPATH)), line, "while it's still open")

	await _table.send(HOST, RequestKinds.NEXT_PHASE)
	assert_eq(_lines(EMPATH).slice(-2), ["P4 left the game.", line])
	assert_string_contains(DayWording.of(_table.view(EMPATH)), line)
	assert_eq(UndoWording.of(_table.view(HOST).undo(), _table.view(HOST)), "closing the vote")
	assert_true(_table.view(HOST).undo()["was_seen"])
