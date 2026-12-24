extends GutTest
## IT-NIGHT: waking players and using their abilities (BotC).
## Seats: 0 Monk, 1 Empath, 2 Poisoner, 3 Imp, 4 Chef, 5 Fortune Teller, 6 Ravenkeeper.

const MONK := 0
const EMPATH := 1
const POISONER := 2
const IMP := 3
const CHEF := 4
const FORTUNE_TELLER := 5
const RAVENKEEPER := 6

var _players: Array[PlayerState]
var _told: Array[Info]


func before_each() -> void:
	_told = []
	_players = (
		TroubleBrewing
		. start(
			[
				Roles.MONK,
				Roles.EMPATH,
				Roles.POISONER,
				Roles.IMP,
				Roles.CHEF,
				Roles.FORTUNE_TELLER,
				Roles.RAVENKEEPER,
			]
		)
	)
	EventBus.info_told.connect(_on_info_told)


func after_each() -> void:
	EventBus.info_told.disconnect(_on_info_told)
	GameManager.reset()


func _on_info_told(info: Info) -> void:
	_told.append(info)


func _first_night() -> void:
	GameManager.set_phase(Phases.FIRST_NIGHT)
	GameManager.start_night()


func _later_night() -> void:
	GameManager.night_number = 1
	GameManager.set_phase(Phases.NIGHT)
	GameManager.start_night()


## Plays the rest of the night. [param picks] is the seats each role picks, by seat. Returns who
## woke, in order.
func _play(picks: Dictionary) -> Array:
	var woken := []
	GameManager.night.wake_next()
	while GameManager.night.current != null:
		var seat := GameManager.night.current.seat_no
		woken.append(seat)
		GameManager.night.act(_at(picks.get(seat, [])))
		GameManager.night.wake_next()
	return woken


func _at(seats: Array) -> Array[PlayerState]:
	var out: Array[PlayerState] = []
	for seat: int in seats:
		out.append(_players[seat])
	return out


func _told_to(seat: int) -> Array:
	return _told.filter(func(i: Info) -> bool: return i.receiver == _players[seat])


func test_it_night_01_dead_spy_does_not_wake() -> void:
	# They still register when dead, but a dead player doesn't see the Grimoire
	var players := TroubleBrewing.start([Roles.SPY, Roles.IMP, Roles.CHEF, Roles.MONK])
	players[0].alive = false
	var woken := NightOrder.wake_list(players, false)
	assert_eq(TestFixtures.seats(woken), [1, 3])


func test_it_night_02_poisoned_player_wakes_and_picks_without_effect() -> void:
	_later_night()
	var woken := _play({POISONER: [MONK], MONK: [CHEF], IMP: [CHEF], FORTUNE_TELLER: [0, 1]})
	assert_has(woken, MONK, "they can't tell they're poisoned")
	assert_false(_players[CHEF].alive, "the protection didn't work")


func test_it_night_03_poisoned_imp_kills_nobody() -> void:
	_later_night()
	var woken := _play({POISONER: [IMP], MONK: [EMPATH], IMP: [CHEF], FORTUNE_TELLER: [0, 1]})
	assert_has(woken, IMP)
	assert_true(_players[CHEF].alive)


func test_it_night_04_nobody_dies_on_the_first_night() -> void:
	_first_night()
	var woken := _play({POISONER: [MONK], FORTUNE_TELLER: [0, 1]})
	assert_eq(woken, [POISONER, CHEF, EMPATH, FORTUNE_TELLER], "not the Imp or the Monk")


func test_it_night_05_player_killed_tonight_does_not_wake_later() -> void:
	_later_night()
	var woken := _play({POISONER: [CHEF], MONK: [CHEF], IMP: [EMPATH], FORTUNE_TELLER: [0, 1]})
	assert_eq(woken, [POISONER, MONK, IMP, FORTUNE_TELLER])
	assert_eq(_told_to(EMPATH), [])


func test_it_night_06_new_imp_does_not_attack_the_same_night() -> void:
	_later_night()
	var picks := {POISONER: [CHEF], MONK: [CHEF], IMP: [IMP], FORTUNE_TELLER: [0, 1]}
	assert_eq(_play(picks), [POISONER, MONK, IMP, EMPATH, FORTUNE_TELLER])
	assert_eq(_players[POISONER].role.id, Roles.IMP)

	GameManager.start_night()
	picks = {MONK: [CHEF], POISONER: [EMPATH], FORTUNE_TELLER: [0, 1]}
	assert_eq(_play(picks), [MONK, POISONER, FORTUNE_TELLER], "the next night they do")
	assert_false(_players[EMPATH].alive)


func test_it_night_07_illegal_picks_are_refused() -> void:
	_later_night()
	var night := GameManager.night
	night.wake_next()
	night.act(_at([CHEF]))

	night.wake_next()
	assert_eq(night.current, _players[MONK])
	assert_false(night.can_pick(_at([])), "too few")
	assert_false(night.can_pick(_at([MONK])), "themselves")
	night.act(_at([MONK]))
	assert_eq(night.current, _players[MONK], "still awake, to pick again")
	night.act(_at([EMPATH]))
	assert_null(night.current)

	night.wake_next()
	night.act(_at([EMPATH]))
	night.wake_next()
	night.act()
	night.wake_next()
	assert_eq(night.current, _players[FORTUNE_TELLER])
	assert_false(night.can_pick(_at([CHEF, CHEF])), "the same player twice")
	assert_true(night.can_pick(_at([CHEF, IMP])))


func test_it_night_08_first_night_tells_evil_about_each_other() -> void:
	_first_night()
	assert_eq(_told.size(), 2, "nobody good")

	var minion := _told_to(POISONER)[0] as EvilInfo
	assert_eq(minion.demon, _players[IMP])
	assert_eq(minion.minions, [], "no other Minions")
	assert_eq(minion.bluffs, [], "bluffs are only for the Demon")

	var demon := _told_to(IMP)[0] as EvilInfo
	assert_eq(demon.minions, _at([POISONER]))
	assert_eq(demon.bluffs.size(), 3)
	for bluff in demon.bluffs:
		assert_false(Teams.is_evil(bluff.team))
		assert_does_not_have(_players.map(func(p: PlayerState) -> RoleDef: return p.role), bluff)

	_later_night()
	assert_eq(_told.size(), 2, "only on the first night")


func test_it_night_09_rule_15_small_games_give_evil_no_information() -> void:
	_players = TroubleBrewing.start(
		[Roles.MONK, Roles.EMPATH, Roles.CHEF, Roles.DRUNK, Roles.POISONER, Roles.IMP]
	)
	_first_night()
	assert_eq(_told, [])


func test_it_night_10_ravenkeeper_killed_tonight_wakes() -> void:
	_later_night()
	var picks := {
		POISONER: [CHEF],
		MONK: [CHEF],
		IMP: [RAVENKEEPER],
		RAVENKEEPER: [IMP],
		FORTUNE_TELLER: [0, 1],
	}
	assert_eq(_play(picks), [POISONER, MONK, IMP, RAVENKEEPER, EMPATH, FORTUNE_TELLER])
	assert_eq((_told_to(RAVENKEEPER)[0] as IdentityInfo).reveal.id(), Roles.IMP)


func test_it_night_11_poisoned_minion_is_told_the_truth_about_becoming_the_imp() -> void:
	_later_night()
	GameManager.form_filler = func(_form: InfoForm) -> void: fail_test("nothing to decide")
	GameManager.add_status(_players[POISONER], Statuses.POISONED)
	GameManager.kill(_players[IMP], _players[IMP], DeathCauses.DEMON)
	var info := _told_to(POISONER)[0] as IdentityInfo
	assert_eq([info.subject, info.reveal.id()], [_players[POISONER], Roles.IMP])


func test_it_night_12_night_stops_when_the_game_ends() -> void:
	for seat in [CHEF, RAVENKEEPER, FORTUNE_TELLER, POISONER]:
		_players[seat].alive = false
	_later_night()
	assert_eq(_play({MONK: [EMPATH], IMP: [MONK]}), [MONK, IMP], "the Empath doesn't wake")
	assert_eq(GameManager.winner, Winners.EVIL)


func test_it_night_13_bluffs_must_be_three_good_roles_not_in_play() -> void:
	var form := EvilForm.new(_players[IMP])
	var free := form.options()
	assert_true(form.is_valid())
	form.pick([free[0], free[1], free[1]] as Array[RoleDef])
	assert_false(form.is_valid(), "a repeat")
	form.pick([free[0], free[1], _players[CHEF].role] as Array[RoleDef])
	assert_false(form.is_valid(), "in play")
	form.pick([free[0], free[1], GameManager.script_role(Roles.SPY)] as Array[RoleDef])
	assert_false(form.is_valid(), "evil")


func test_it_night_14_undertaker_only_wakes_after_an_execution() -> void:
	_players = TroubleBrewing.start(
		[Roles.UNDERTAKER, Roles.CHEF, Roles.SPY, Roles.IMP, Roles.MONK]
	)
	assert_false(NightOrder.wake_list(_players, false).has(_players[0]))
	GameManager.execute(_players[1])
	assert_true(NightOrder.wake_list(_players, false).has(_players[0]))
