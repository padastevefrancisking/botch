extends GutTest
## Someone leaves around the Storyteller's choices before the first night (RULE-40). Side 0 is the
## host and the Storyteller.

const HOST := OnlineTable.HOST
const IMP := 1
const SCARLET_WOMAN := 2
const FORTUNE_TELLER := 3
const DRUNK := 4
const CHEF := 5
const EMPATH := 6
const POISONER := 8
const EIGHT := [
	Roles.IMP,
	Roles.SCARLET_WOMAN,
	Roles.FORTUNE_TELLER,
	Roles.DRUNK,
	Roles.CHEF,
	Roles.EMPATH,
	Roles.MONK,
	Roles.SLAYER
]
## With a second Minion.
const TEN := [
	Roles.IMP,
	Roles.SCARLET_WOMAN,
	Roles.FORTUNE_TELLER,
	Roles.VIRGIN,
	Roles.CHEF,
	Roles.EMPATH,
	Roles.MONK,
	Roles.POISONER,
	Roles.SLAYER,
	Roles.MAYOR
]
const OK := RefuseReasons.NONE

var _table: OnlineTable


func before_each() -> void:
	_table = add_child_autofree(OnlineTable.new())


func after_each() -> void:
	await _table.close()


func test_it_depart_13_rule_10_imp_leaves_during_the_setup_questions() -> void:
	await _start(TEN)
	var old_imp := _table.id(IMP)
	assert_eq(_question()["reason"], ChoiceReasons.RED_HERRING)
	await _leave(IMP)

	var asked_for_bluffs := []
	while not _question().is_empty():
		if _question().get("kind") == InfoKinds.EVIL:
			asked_for_bluffs.append(_question()["info"]["receiver"])
		await _table.confirm()
	var new_imp := _table.id(SCARLET_WOMAN)
	assert_eq(asked_for_bluffs, [new_imp])
	assert_eq(_evil_info(SCARLET_WOMAN)["demon"], new_imp)
	assert_eq(_evil_info(SCARLET_WOMAN)["minions"], [_table.id(POISONER)])
	assert_eq(_evil_info(POISONER)["demon"], new_imp)
	assert_eq(_evil_info(POISONER)["minions"], [])
	for side: int in [SCARLET_WOMAN, POISONER]:
		assert_false(var_to_str(_evil_info(side)).contains(old_imp))


func test_it_depart_14_rule_40_minion_leaves_during_the_setup_questions() -> void:
	await _start(TEN)
	await _leave(POISONER)
	await _table.confirm_all()
	assert_eq(_evil_info(IMP)["minions"], [_table.id(SCARLET_WOMAN)])
	assert_false(_evil_info(IMP)["bluffs"].has(Roles.POISONER))
	assert_eq(_evil_info(SCARLET_WOMAN)["minions"], [])


func test_it_setup_07_rule_40_no_questions_about_someone_who_left() -> void:
	await _start(EIGHT)
	assert_eq(_question()["reason"], ChoiceReasons.RED_HERRING)
	await _leave(FORTUNE_TELLER)
	assert_eq(_question()["reason"], ChoiceReasons.DRUNK_FAKE_ROLE)
	await _leave(DRUNK)
	assert_eq(_question()["kind"], InfoKinds.EVIL, "only the bluffs are left")
	assert_eq(await _table.confirm(), OK)
	assert_eq(_table.view(IMP).phase(), Phases.FIRST_NIGHT)


func test_it_setup_07_rule_40_they_leave_during_a_later_question() -> void:
	await _start(EIGHT)
	await _table.confirm(_table.id(CHEF))
	assert_eq(_question()["reason"], ChoiceReasons.DRUNK_FAKE_ROLE)
	await _leave(FORTUNE_TELLER)
	assert_eq(_question()["reason"], ChoiceReasons.DRUNK_FAKE_ROLE)
	assert_false(_table.player(CHEF).has_status(Statuses.RED_HERRING))


func test_it_setup_07_rule_40_theirs_was_the_only_question() -> void:
	await _start([Roles.IMP, Roles.POISONER, Roles.FORTUNE_TELLER, Roles.CHEF, Roles.EMPATH])
	assert_eq(_question()["reason"], ChoiceReasons.RED_HERRING)
	await _leave(FORTUNE_TELLER)
	assert_eq(_question(), {})
	assert_eq(_table.view(IMP).phase(), Phases.FIRST_NIGHT)


## The answers from before belong to other questions now, so they are all asked again.
func test_it_undo_25_st_13_rule_40_undoing_the_start_after_someone_left() -> void:
	# The Chef is the red herring
	for gone: int in [FORTUNE_TELLER, DRUNK, CHEF, IMP]:
		await _start(EIGHT)
		assert_eq(await _table.confirm(_table.id(CHEF)), OK)
		assert_eq(await _table.confirm(Roles.MAYOR), OK)
		assert_eq(await _table.confirm([Roles.SAINT, Roles.VIRGIN, Roles.SOLDIER]), OK)
		assert_eq(_table.view(EMPATH).phase(), Phases.FIRST_NIGHT)
		await _leave(gone)

		assert_eq(await _table.send(HOST, RequestKinds.UNDO), OK)
		assert_false(_question().is_empty(), "side %d left" % gone)
		assert_eq(_table.view(EMPATH).phase(), Phases.SETUP)
		await _table.confirm_all()
		assert_eq(_table.view(EMPATH).phase(), Phases.FIRST_NIGHT)

		# These answers fit, so another undo only asks the last one again
		assert_eq(await _table.send(HOST, RequestKinds.UNDO), OK)
		assert_eq(_question()["kind"], InfoKinds.EVIL)
		await _table.confirm()
		assert_eq(_table.view(EMPATH).phase(), Phases.FIRST_NIGHT)
		await _table.close()
		_table = add_child_autofree(OnlineTable.new())


func _start(role_ids: Array) -> void:
	await _table.open(role_ids.size())
	await _table.start_game(role_ids, false)


func _leave(side: int) -> void:
	var id := _table.id(side)
	_table.sides[side].leave_room()
	await _table.until(func() -> bool: return GameManager.player_by_id(id).departed)
	await _table.settle()


func _question() -> Dictionary:
	return _table.view(HOST).question()


## What [param side] learned about the other evil players.
func _evil_info(side: int) -> Dictionary:
	for entry in _table.view(side).log_entries:
		if entry.kind == LogKinds.TOLD and entry.data["info"]["kind"] == InfoKinds.EVIL:
			return entry.data["info"]
	return {}
