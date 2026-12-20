extends GutTest
## IT-FORM: OneOfForm, "one of these players is the ___". The Storyteller decides it in one step.
## Seats: 0 Washerwoman (the receiver), 1 Chef, 2 Empath, 3 Poisoner, 4 Imp. The Butler is on the
## script but not in play.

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
	_start()


func after_each() -> void:
	GameManager.reset()


## Starts the game. [param minion_ability] replaces the Poisoner's ability.
func _start(minion_ability: Ability = null) -> void:
	var in_play: Array[RoleDef] = [
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.WASHERWOMAN, WasherwomanAbility.new()),
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.CHEF),
		TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.EMPATH),
		TestFixtures.role(Teams.Kind.MINION, Roles.POISONER, minion_ability),
		TestFixtures.role(Teams.Kind.DEMON, Roles.IMP),
	]
	var script: Array[RoleDef] = []
	script.assign(in_play)
	script.append(TestFixtures.role(Teams.Kind.OUTSIDER, Roles.BUTLER))
	GameManager.setup(in_play, script)
	_players = GameManager.players


## "One of [param shown] players is a [param team] role", offering what the Washerwoman's ability
## would. With [param none], "none in play" may be said too.
func _form(team := Teams.Kind.TOWNSFOLK, shown := 2, none := false) -> OneOfForm:
	var ability := _players[ME].ability as WasherwomanAbility
	var none_of: Reveal = TeamReveal.new(team) if none else null
	return OneOfForm.new(_players[ME], ability.role_reveals(team), shown, none_of)


func _poison_me() -> void:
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
		f.pick(RoleReveal.new(role_id), _seats(seats))
	GameManager.tell(form)


func _told() -> Info:
	return get_signal_parameters(EventBus, "info_told")[0]


func test_it_form_01_healthy_player_costs_one_decision() -> void:
	_tell(_form(), Roles.EMPATH, [EMPATH, DEMON])
	assert_eq(_asked, 1)
	assert_signal_emit_count(EventBus, "info_told", 1)
	assert_eq(_told().reveal.id(), Roles.EMPATH)
	assert_eq(TestFixtures.seats(_told().among), [EMPATH, DEMON])


func test_it_form_02_poisoned_player_costs_one_decision() -> void:
	_poison_me()
	var chosen := [0]
	GameManager.storyteller = func(options: Array, _reason: StringName) -> Variant:
		chosen[0] += 1
		return options[0]
	# Neither shown player is a Townsfolk: a poisoned player may be told something fully false.
	_tell(_form(), Roles.CHEF, [MINION, DEMON])
	assert_eq(_asked, 1)
	assert_eq(chosen[0], 0, "not asked again for a false version")
	assert_eq(_told().reveal.id(), Roles.CHEF)
	assert_eq(TestFixtures.seats(_told().among), [MINION, DEMON])


func test_it_form_03_not_asked_when_there_is_one_answer() -> void:
	_tell(_form(Teams.Kind.OUTSIDER, 2, true), Roles.BUTLER, [CHEF, EMPATH])
	assert_eq(_asked, 0, "no Outsiders, so the answer can only be 'none'")
	assert_true(_told() is CountInfo)
	_tell(_form(Teams.Kind.MINION, 4), Roles.POISONER, [CHEF, EMPATH, MINION, DEMON])
	assert_eq(_asked, 0, "one Minion and everyone shown, so there's nothing to choose")


func test_it_form_04_healthy_player_cannot_be_told_a_lie() -> void:
	_tell(_form(), Roles.CHEF, [EMPATH, MINION])
	assert_push_error("Invalid form answer")
	assert_eq(_told().reveal.id(), Roles.CHEF)
	assert_has(_told().among, _players[CHEF], "replaced with a true answer")


func test_it_form_05_poisoned_player_is_never_offered_their_own_role() -> void:
	# Only one player has each role, so being shown their own would give the poison away.
	_poison_me()
	var form := _form()
	assert_false(RoleReveal.new(Roles.WASHERWOMAN).is_in(form.reveals))
	form.pick(RoleReveal.new(Roles.WASHERWOMAN), _seats([CHEF, EMPATH]))
	assert_false(form.is_valid())


func test_it_form_06_two_lookalikes_are_not_exactly_one() -> void:
	# The Poisoner registers as the Chef, so two players look like the Chef.
	var chef := TestFixtures.role(Teams.Kind.TOWNSFOLK, Roles.CHEF)
	_start(TestFixtures.register_as(chef))
	var form := _form()
	form.pick(RoleReveal.new(Roles.CHEF), _seats([CHEF, MINION]))
	assert_false(form.is_valid(), "both shown players look like the Chef")
	form.pick(RoleReveal.new(Roles.CHEF), _seats([MINION, EMPATH]))
	assert_true(form.is_valid(), "the Poisoner is the one Chef")


func test_it_form_07_the_truth_is_available_to_a_poisoned_player() -> void:
	_poison_me()
	var form := _form()
	var empath := RoleReveal.new(Roles.EMPATH)
	assert_true(form.is_true(), "starts on a true answer")
	assert_eq(form.matches(empath), _seats([EMPATH]), "and shows who really matches")

	form.pick(empath, _seats([CHEF, MINION]))
	assert_true(form.is_valid())
	assert_false(form.is_true(), "the Empath isn't one of them")
	form.pick(empath, _seats([MINION, EMPATH]))
	assert_true(form.is_valid())
	assert_true(form.is_true())


func test_it_form_08_rejects_the_wrong_players() -> void:
	_poison_me()
	var form := _form()
	var bad := {
		"too few": [CHEF],
		"too many": [CHEF, EMPATH, MINION],
		"the same player twice": [CHEF, CHEF],
		"the receiver": [ME, CHEF],
	}
	for label: String in bad:
		form.pick(RoleReveal.new(Roles.CHEF), _seats(bad[label]))
		assert_false(form.is_valid(), label)


func test_it_form_09_more_players_can_be_shown() -> void:
	_tell(_form(Teams.Kind.TOWNSFOLK, 3), Roles.EMPATH, [DEMON, EMPATH, CHEF])
	assert_eq(_told().to_view()["among"], [&"p1", &"p2", &"p4"], "three players, in seat order")


func test_it_form_10_none_in_play_needs_to_be_true_or_a_poisoned_receiver() -> void:
	var form := _form(Teams.Kind.MINION, 2, true)
	form.pick_none()
	assert_false(form.is_valid(), "healthy, and the Poisoner is in play")

	form = _form(Teams.Kind.MINION, 2, false)
	form.pick_none()
	assert_false(form.is_valid(), "never without something to say 'none' about")

	_poison_me()
	form = _form(Teams.Kind.MINION, 2, true)
	form.pick_none()
	assert_true(form.is_valid(), "a poisoned receiver may be told 'none' falsely")


func test_it_form_11_poisoned_player_may_be_shown_a_role_that_is_not_in_play() -> void:
	_poison_me()
	var form := _form(Teams.Kind.OUTSIDER, 2, true)
	assert_true(form.picked_none, "starts on the truth: no Outsiders")
	form.pick(RoleReveal.new(Roles.BUTLER), _seats([CHEF, EMPATH]))
	assert_true(form.is_valid())
	assert_true(form.to_info() is OneOfInfo)
