extends GutTest
## IT-FORM: the Storyteller decides "one of these is the ___" info in a single step
## (rules.md glossary "Hexed", RULE-50).

const ME := 0
const CHEF := 1
const EMPATH := 2
const MINION := 3
const DEMON := 4

var _players: Array[PlayerState]
var _asked := 0


func before_each() -> void:
	_asked = 0
	watch_signals(EventBus)
	_players = (
		TestFixtures
		. start(
			[
				TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.WASHERWOMAN),
				TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.CHEF),
				TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.EMPATH),
				TestFixtures.role(Teams.Kind.MINION, Roles.POISONER),
				TestFixtures.role(Teams.Kind.DEMON, Roles.IMP),
			]
		)
	)


func after_each() -> void:
	GameManager.reset()


func _form(team := Teams.Kind.TOWNSFOLK, shown := 2) -> OneOfForm:
	return OneOfForm.new(_players[ME], team, shown)


func _hex_me() -> void:
	GameManager.add_status(_players[ME], Statuses.POISONED)


func _seats(list: Array) -> Array[PlayerState]:
	var out: Array[PlayerState] = []
	for seat: int in list:
		out.append(_players[seat])
	return out


## Tells the form, with a Storyteller who answers [param role_id] and [param seats].
func _tell(form: OneOfForm, role_id: StringName, seats: Array) -> void:
	GameManager.form_filler = func(f: OneOfForm) -> void:
		_asked += 1
		f.pick(role_id, _seats(seats))
	GameManager.tell_form(form)


func _told() -> OneOfInfo:
	return get_signal_parameters(EventBus, "info_told")[0] as OneOfInfo


func test_it_form_01_healthy_player_costs_one_decision() -> void:
	_tell(_form(), Roles.EMPATH, [EMPATH, DEMON])
	assert_eq(_asked, 1)
	assert_signal_emit_count(EventBus, "info_told", 1)
	assert_eq(_told().reveal.id(), Roles.EMPATH)
	assert_eq(TestFixtures.seats(_told().among), [EMPATH, DEMON])


func test_it_form_02_rule_50_hexed_player_costs_one_decision() -> void:
	_hex_me()
	GameManager.storyteller = func(options: Array, _reason: StringName) -> Variant:
		_asked += 1
		return options[0]
	# Neither shown player is a Townsfolk: a hexed player may be told something fully false.
	_tell(_form(), Roles.CHEF, [MINION, DEMON])
	assert_eq(_asked, 1, "not asked again for a false version")
	assert_eq(_told().reveal.id(), Roles.CHEF)
	assert_eq(TestFixtures.seats(_told().among), [MINION, DEMON])


func test_it_form_03_not_asked_when_there_is_one_answer() -> void:
	_tell(_form(Teams.Kind.OUTSIDER), Roles.BUTLER, [CHEF, EMPATH])
	assert_eq(_asked, 0, "no Outsiders, so the answer can only be zero")
	_tell(_form(Teams.Kind.MINION, 4), Roles.POISONER, [CHEF, EMPATH, MINION, DEMON])
	assert_eq(_asked, 0, "one Minion and everyone shown, so there's nothing to choose")


func test_it_form_04_rule_50_healthy_player_cannot_be_told_a_lie() -> void:
	_tell(_form(), Roles.CHEF, [EMPATH, MINION])
	assert_push_error("Invalid form answer")
	assert_eq(_told().reveal.id(), Roles.CHEF)
	assert_has(_told().among, _players[CHEF], "replaced with a true answer")


func test_it_form_05_hexed_player_is_never_offered_their_own_role() -> void:
	# No role appears twice (RULE-04), so it would tell them they're hexed.
	_hex_me()
	var form := _form()
	assert_does_not_have(form.roles, Roles.WASHERWOMAN)
	form.pick(Roles.WASHERWOMAN, _seats([CHEF, EMPATH]))
	assert_false(form.is_valid())


func test_it_form_06_own_role_is_not_shown_even_if_someone_registers_as_it() -> void:
	_players[MINION].ability = TestFixtures.register_as(_players[ME].role)
	_players[MINION].ability.me = _players[MINION]
	var form := _form()
	assert_does_not_have(form.roles, Roles.WASHERWOMAN)
	assert_does_not_have(form.matches, _players[MINION])


func test_it_form_07_rule_50_the_truth_is_available_to_a_hexed_player() -> void:
	_hex_me()
	var form := _form()
	assert_true(form.is_true(), "starts on a true answer")
	assert_eq(form.matches[_players[EMPATH]], Roles.EMPATH, "and shows what's true")

	form.pick(Roles.EMPATH, _seats([CHEF, MINION]))
	assert_true(form.is_valid())
	assert_false(form.is_true(), "the Empath isn't one of them")
	form.pick(Roles.EMPATH, _seats([MINION, EMPATH]))
	assert_true(form.is_valid())
	assert_true(form.is_true())


func test_it_form_08_rejects_the_wrong_players() -> void:
	_hex_me()
	var form := _form()
	var bad := {
		"too few": [CHEF],
		"too many": [CHEF, EMPATH, MINION],
		"the same player twice": [CHEF, CHEF],
		"the receiver": [ME, CHEF],
	}
	for label: String in bad:
		form.pick(Roles.CHEF, _seats(bad[label]))
		assert_false(form.is_valid(), label)


func test_it_form_09_more_players_can_be_shown() -> void:
	_tell(_form(Teams.Kind.TOWNSFOLK, 3), Roles.EMPATH, [DEMON, EMPATH, CHEF])
	assert_eq(_told().to_view()["among"], [&"p1", &"p2", &"p4"], "three players, in seat order")
