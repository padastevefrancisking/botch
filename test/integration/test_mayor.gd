extends GutTest
## IT-MAYOR: good wins if the day ends with 3 players alive and no execution. If the Mayor (BotC)
## would die at night, the Storyteller may kill another player instead.
## Seats: 0 Mayor, 1 Imp, 2 Chef, 3 Soldier, 4 Washerwoman, 5 Guardian (see below).

const TEAMS := {
	Roles.MAYOR: Teams.Kind.TOWNSFOLK,
	Roles.IMP: Teams.Kind.DEMON,
	Roles.CHEF: Teams.Kind.TOWNSFOLK,
	Roles.SOLDIER: Teams.Kind.TOWNSFOLK,
	Roles.WASHERWOMAN: Teams.Kind.TOWNSFOLK,
}

var _players: Array[PlayerState]
## Every MAYOR_REDIRECT question the Storyteller was asked, as its options.
var _asked: Array = []


## Stops Demon attacks on seat [member seat] while switched on, like a Tea Lady would.
class Guardian:
	extends Ability

	@export var seat := -1

	func modify(query: Query) -> void:
		var attack := query as AttackQuery
		if attack != null and attack.target.seat_no == seat:
			attack.prevented = true


func before_each() -> void:
	watch_signals(EventBus)
	var roles: Array[RoleDef] = [
		_role(Roles.MAYOR, MayorAbility.new()),
		_role(Roles.IMP),
		_role(Roles.CHEF),
		_role(Roles.SOLDIER, SoldierAbility.new()),
		_role(Roles.WASHERWOMAN),
		TestFixtures.role(Teams.Kind.TOWNSFOLK, &"ROLE_TEST_GUARDIAN", Guardian.new()),
	]
	_players = TestFixtures.start(roles)
	_asked = []
	GameManager.set_phase(Phases.NIGHT)


func after_each() -> void:
	GameManager.reset()


func _role(id: StringName, ability: Ability = null) -> RoleDef:
	return TestFixtures.role(TEAMS[id], id, ability)


## The Storyteller redirects to [param seat] (the Mayor's own seat means no redirect).
func _storyteller_picks(seat: int) -> void:
	GameManager.storyteller = func(options: Array, reason: StringName) -> Variant:
		if reason != ChoiceReasons.MAYOR_REDIRECT:
			return options[0]
		_asked.append(options)
		return _players[seat]


func _imp_attacks_the_mayor() -> void:
	GameManager.kill(_players[0], _players[1], DeathCauses.DEMON)


## Leaves the Mayor, the Imp and the Chef alive.
func _leave_three_alive() -> void:
	for seat in [3, 4, 5]:
		_players[seat].alive = false


func _end_day(executed_today: bool) -> void:
	GameManager.check_win(DayEndContext.new(executed_today))


func test_it_mayor_01_good_wins_with_three_alive_and_no_execution() -> void:
	_leave_three_alive()
	GameManager.check_win()
	assert_eq(GameManager.winner, Winners.NONE, "not before the day ends")

	_end_day(false)
	assert_signal_emitted_with_parameters(EventBus, "game_over", [Winners.GOOD])


func test_it_mayor_02_an_execution_today_stops_the_win() -> void:
	_leave_three_alive()
	_end_day(true)
	assert_eq(GameManager.winner, Winners.NONE)


func test_it_mayor_03_executing_a_dead_player_stops_the_win() -> void:
	_leave_three_alive()
	var dead: PlayerState = _players.filter(func(p: PlayerState) -> bool: return not p.alive)[0]
	GameManager.set_phase(Phases.NOMINATIONS)
	GameManager.day.on_block = dead
	GameManager.day.end()
	assert_eq(GameManager.day.executed, dead)
	assert_eq(GameManager.winner, Winners.NONE)


func test_it_mayor_04_four_alive_is_not_enough() -> void:
	_leave_three_alive()
	_players[3].alive = true
	_end_day(false)
	assert_eq(GameManager.winner, Winners.NONE)


func test_it_mayor_05_poisoned_mayor_does_not_win() -> void:
	_leave_three_alive()
	GameManager.add_status(_players[0], Statuses.POISONED)
	_end_day(false)
	assert_eq(GameManager.winner, Winners.NONE)


func test_it_mayor_06_storyteller_kills_another_player_instead() -> void:
	_players[5].departed = true
	_storyteller_picks(2)
	_imp_attacks_the_mayor()
	assert_true(_players[0].alive, "the Mayor survives")
	assert_false(_players[2].alive, "the Chef dies instead")
	assert_signal_emitted_with_parameters(EventBus, "player_died", [&"p2", DeathCauses.DEMON])
	assert_eq(_asked.size(), 1)
	assert_eq(_asked[0][0], _players[0], "the Mayor is first: letting them die is an option")
	assert_false(_asked[0].has(_players[5]), "someone who left isn't offered")


func test_it_mayor_07_redirect_onto_a_safe_player_kills_nobody() -> void:
	_storyteller_picks(3)
	_imp_attacks_the_mayor()
	assert_true(_players[0].alive)
	assert_true(_players[3].alive, "the Soldier is safe from the Demon")

	GameManager.add_status(_players[2], Statuses.PROTECTED)
	_storyteller_picks(2)
	_imp_attacks_the_mayor()
	assert_true(_players[0].alive)
	assert_true(_players[2].alive, "the Monk's protection still counts")
	assert_signal_not_emitted(EventBus, "player_died")


func test_it_mayor_08_default_storyteller_lets_the_mayor_die() -> void:
	_imp_attacks_the_mayor()
	assert_false(_players[0].alive)


func test_it_mayor_09_poisoned_mayor_is_not_redirected() -> void:
	GameManager.add_status(_players[0], Statuses.POISONED)
	_storyteller_picks(2)
	_imp_attacks_the_mayor()
	assert_false(_players[0].alive, "the poisoned Mayor dies")
	assert_true(_players[2].alive)
	assert_eq(_asked.size(), 0, "the Storyteller isn't asked")


func test_it_mayor_10_a_prevented_attack_is_not_redirected() -> void:
	(_players[5].ability as Guardian).seat = 0
	_storyteller_picks(2)
	_imp_attacks_the_mayor()
	assert_true(_players[0].alive)
	assert_true(_players[2].alive, "the Mayor wasn't going to die, so nobody dies instead")


func test_it_mayor_11_dead_mayor_does_not_win() -> void:
	_leave_three_alive()
	_players[0].alive = false
	_players[4].alive = true
	_end_day(false)
	assert_eq(GameManager.winner, Winners.NONE, "3 are alive, but the Mayor isn't one of them")


func test_it_mayor_12_drunk_who_believes_they_are_the_mayor_does_not_win() -> void:
	var roles: Array[RoleDef] = [
		TestFixtures.role(Teams.Kind.OUTSIDER, Roles.DRUNK, DrunkAbility.new()),
		_role(Roles.IMP),
		_role(Roles.CHEF),
	]
	_players = TestFixtures.start(roles)
	(_players[0].ability as DrunkAbility).believe(_role(Roles.MAYOR, MayorAbility.new()))
	_end_day(false)
	assert_eq(GameManager.winner, Winners.NONE)


func test_it_mayor_13_redirect_onto_a_dead_player_kills_nobody() -> void:
	_players[4].alive = false
	_storyteller_picks(4)
	_imp_attacks_the_mayor()
	assert_true(_asked[0].has(_players[4]), "a way to let nobody die")
	assert_true(_players[0].alive)
	assert_signal_not_emitted(EventBus, "player_died")
