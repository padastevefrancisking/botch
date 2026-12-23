extends GutTest
## IT-NIGHT: running a whole night (BotC). [method GameManager.run_night] is still a stub, so most
## of these are pending: each says what should happen, and gets a body once there's something to
## call.


func after_each() -> void:
	GameManager.reset()


func test_it_night_01_dead_spy_does_not_wake() -> void:
	# They still register when dead, but a dead player doesn't see the Grimoire
	var players := TroubleBrewing.start([Roles.SPY, Roles.IMP, Roles.CHEF, Roles.MONK])
	players[0].alive = false
	var woken := NightOrder.wake_list(players, false)
	assert_eq(TestFixtures.seats(woken), [1, 3])


func test_it_night_02_poisoned_player_wakes_and_picks_without_effect() -> void:
	pending("Needs run_night: a poisoned Monk still picks, but the Imp's attack works")


func test_it_night_03_poisoned_imp_kills_nobody() -> void:
	pending("Needs run_night: a poisoned Imp still picks, but nobody dies")


func test_it_night_04_nobody_dies_on_the_first_night() -> void:
	pending("Needs run_night: the Imp and Monk don't wake on the first night")


func test_it_night_05_player_killed_tonight_does_not_wake_later() -> void:
	pending("Needs run_night: an Empath the Imp just killed learns nothing")


func test_it_night_06_new_imp_does_not_attack_the_same_night() -> void:
	pending("Needs run_night: after the Imp kills themselves, the new Imp waits a night")


func test_it_night_07_illegal_picks_are_refused() -> void:
	pending("Needs run_night: one pick, the same player twice, or themselves for the Monk")


func test_it_night_08_first_night_tells_evil_about_each_other() -> void:
	pending("Needs run_night: the Imp learns their Minions and 3 good roles not in play")
