extends GutTest
## IT-ASK-24: the Storyteller's answer to each kind of form (ST-11), which arrives from another
## computer and can be anything. Seats: 0 Imp, 1 Poisoner, 2 Monk, 3 Slayer, 4 Virgin, 5 Mayor,
## 6 Saint.

const MONK := 2

var _players: Array[PlayerState]


func before_each() -> void:
	_players = TroubleBrewing.start(
		[
			Roles.IMP,
			Roles.POISONER,
			Roles.MONK,
			Roles.SLAYER,
			Roles.VIRGIN,
			Roles.MAYOR,
			Roles.SAINT
		]
	)
	GameManager.add_status(_players[MONK], Statuses.POISONED)


func after_each() -> void:
	GameManager.reset()


## The [param form] takes [param good] and says so. It refuses each of [param bad], and then says
## what it said at first.
func _check(form: InfoForm, good: Variant, bad: Array) -> Dictionary:
	var question := InfoQuestion.new(form)
	assert_eq(question.to_view()["kind"], form.to_info().kind(), "so the screen knows how to ask")
	var at_first := form.to_info().to_view()
	for answer: Variant in bad + [null, NAN, Vector2.ZERO, &"", [[]], {1: 2}]:
		assert_false(question.take(answer), str(answer))
		assert_eq(form.to_info().to_view(), at_first, "back to the default")

	assert_true(question.take(good), str(good))
	assert_ne(form.to_info().to_view(), at_first)
	return form.to_info().to_view()


func test_it_ask_24_st_11_count() -> void:
	var form := CountForm.new(_players[MONK], AlignmentReveal.new(true), _players.slice(0, 2))
	assert_eq(form.options_view(), {"highest": 2})
	assert_eq(_check(form, 0, [3, -1, true, 1.0])["count"], 0)


func test_it_ask_24_st_11_pairs() -> void:
	var form := PairForm.new(_players[MONK], AlignmentReveal.new(true))
	assert_eq(form.options_view(), {"highest": 7})
	assert_eq(_check(form, 7, [8, -1, "1"])["count"], 7)


func test_it_ask_24_st_11_yes_or_no() -> void:
	var form := YesNoForm.new(
		_players[MONK], TeamReveal.new(Teams.Kind.DEMON), _players.slice(0, 2)
	)
	assert_false(_check(form, false, [0, "false"])["yes"])


func test_it_ask_24_st_11_one_of() -> void:
	var reveals: Array[Reveal] = [RoleReveal.new(Roles.SAINT), RoleReveal.new(Roles.RECLUSE)]
	var form := OneOfForm.new(_players[MONK], reveals, 2, TeamReveal.new(Teams.Kind.OUTSIDER))
	assert_eq(form.options_view()["reveals"], [Roles.SAINT, Roles.RECLUSE])
	assert_eq(form.options_view()["seen"][&"p6"], Roles.SAINT)
	assert_true(form.options_view()["can_say_none"])

	var bad := [
		{"reveal": Roles.RECLUSE},
		{"players": [&"p0", &"p1"]},
		{"reveal": Roles.CHEF, "players": [&"p0", &"p1"]},
		{"reveal": Roles.RECLUSE, "players": [&"p0"]},
		{"reveal": Roles.RECLUSE, "players": [&"p0", &"p0"]},
		{"reveal": Roles.RECLUSE, "players": [&"p0", &"p2"]},
		{"reveal": Roles.RECLUSE, "players": [&"p0", &"p99"]},
		{"reveal": Roles.RECLUSE, "players": [&"p0", 1]},
		{"reveal": 1, "players": [&"p0", &"p1"]},
		{"none": 1},
	]
	var good := {"reveal": Roles.RECLUSE, "players": [&"p5", &"p0"]}
	assert_eq(_check(form, good, bad)["among"], [&"p0", &"p5"])

	assert_true(InfoQuestion.new(form).take({"none": true}))
	assert_eq(form.to_info().to_view()["count"], 0)


func test_it_ask_24_st_11_role_of_one_player() -> void:
	var form := IdentityForm.new(_players[MONK], [_players[0], _players[3]], RevealKinds.ROLE)
	assert_eq(form.options_view()["reveals"].keys(), [&"p0", &"p3"])
	var bad := [
		{"player": &"p0"},
		{"reveal": Roles.CHEF},
		{"player": &"p1", "reveal": Roles.CHEF},
		{"player": &"p99", "reveal": Roles.CHEF},
		{"player": &"p0", "reveal": Roles.MONK},
		{"player": &"p0", "reveal": 5},
	]
	var view := _check(form, {"player": &"p3", "reveal": Roles.CHEF}, bad)
	assert_eq([view["subject"], view["reveal_id"]], [&"p3", Roles.CHEF])


func test_it_ask_24_st_11_bluffs() -> void:
	var form := EvilForm.new(_players[0])
	assert_false(form.options_view()["bluffs"].has(Roles.MONK), "in play")
	var good := [Roles.BUTLER, Roles.RECLUSE, Roles.CHEF]
	var bad := [
		[Roles.CHEF, Roles.BUTLER],
		[Roles.CHEF, Roles.CHEF, Roles.BUTLER],
		[Roles.CHEF, Roles.MONK, Roles.BUTLER],
		[Roles.CHEF, Roles.SPY, Roles.BUTLER],
		[Roles.CHEF, "nonsense", Roles.BUTLER],
		[Roles.CHEF, 1, Roles.BUTLER],
		Roles.CHEF,
	]
	assert_eq(_check(form, good, bad)["bluffs"], good)
	assert_false(EvilForm.new(_players[1]).needs_confirming(), "a Minion's info never changes")


func test_it_ask_24_st_11_grimoire() -> void:
	var players := TroubleBrewing.start(
		[Roles.IMP, Roles.SPY, Roles.MONK, Roles.SLAYER, Roles.VIRGIN]
	)
	GameManager.add_status(players[1], Statuses.POISONED)
	var form := GrimoireForm.new(players[1])
	var bad := [
		{&"p1": Roles.CHEF},
		{&"p0": "nonsense"},
		{&"p0": 1},
		{&"p99": Roles.CHEF},
		{&"p0": Roles.CHEF, &"p99": Roles.CHEF},
	]
	var view := _check(form, {&"p0": Roles.CHEF}, bad)
	assert_eq(view["entries"][0]["role_id"], Roles.CHEF)
	assert_eq(view["entries"][2]["role_id"], Roles.MONK)
