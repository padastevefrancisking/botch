extends GutTest
## IT-KILL: GameManager.kill with protection, preventing abilities and poison (rules.md §7).
## Seat 0 is the Demon, seat 1 the target.

var _players: Array[PlayerState]


func before_each() -> void:
	watch_signals(EventBus)


func after_each() -> void:
	GameManager.reset()


func _start(target_ability: Ability = null) -> void:
	var roles := TestFixtures.roles([Teams.Kind.DEMON, Teams.Kind.TOWNSFOLK, Teams.Kind.TOWNSFOLK])
	if target_ability != null:
		roles[1].ability = target_ability
	_players = TestFixtures.start(roles)


func _attack() -> void:
	GameManager.kill(_players[1], _players[0], DeathCauses.DEMON)


func test_it_kill_01_demon_attack_kills_and_tells_everyone() -> void:
	_start()
	_attack()
	assert_false(_players[1].alive)
	assert_signal_emit_count(EventBus, "player_died", 1)
	assert_signal_emitted_with_parameters(EventBus, "player_died", [&"p1", DeathCauses.DEMON])


func test_it_kill_02_protected_player_survives_the_demon() -> void:
	_start()
	GameManager.add_status(_players[1], Statuses.PROTECTED)
	_attack()
	assert_true(_players[1].alive)
	assert_signal_not_emitted(EventBus, "player_died")


func test_it_kill_03_rule_26_protection_does_not_stop_an_execution() -> void:
	_start()
	GameManager.add_status(_players[1], Statuses.PROTECTED)
	GameManager.kill(_players[1], null, DeathCauses.EXECUTION)
	assert_false(_players[1].alive)


func test_it_kill_04_preventing_ability_survives_the_demon() -> void:
	_start(TestFixtures.PreventAttack.new())
	_attack()
	assert_true(_players[1].alive)
	assert_signal_not_emitted(EventBus, "player_died")


func test_it_kill_05_poisoned_preventing_ability_fails() -> void:
	_start(TestFixtures.PreventAttack.new())
	GameManager.add_status(_players[1], Statuses.POISONED)
	_attack()
	assert_false(_players[1].alive, "a poisoned player's ability fails")


func test_it_kill_06_killing_someone_not_in_play_does_nothing() -> void:
	_start()
	_attack()
	_attack()
	_players[2].departed = true
	GameManager.kill(_players[2], _players[0], DeathCauses.DEMON)
	assert_signal_emit_count(EventBus, "player_died", 1, "only the first death is announced")
	assert_true(_players[2].alive, "a departed player is not killed")
