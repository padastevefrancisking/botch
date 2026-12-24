extends GutTest
## E2E-NET: whole online games. Side 0 is the host and the Storyteller, and the players are 1 Imp,
## 2 Poisoner, 3 Monk, 4 Undertaker, 5 Slayer.

const HOST := OnlineTable.HOST
const IMP := 1
const POISONER := 2
const MONK := 3
const UNDERTAKER := 4
const SLAYER := 5

var _table: OnlineTable


func before_each() -> void:
	_table = add_child_autofree(OnlineTable.new())


func after_each() -> void:
	await _table.close()


func test_e2e_net_01_net_04_game_played_with_requests_only() -> void:
	await _table.open(5)
	await _table.start_game([Roles.IMP, Roles.POISONER, Roles.MONK, Roles.UNDERTAKER, Roles.SLAYER])
	await _table.play_night({POISONER: [SLAYER]})
	await _table.vote(IMP, SLAYER, [IMP, POISONER, MONK])
	await _table.next_phase(Phases.NIGHT)
	await _table.play_night({POISONER: [MONK], MONK: [UNDERTAKER], IMP: [UNDERTAKER]})

	# The Undertaker died before they could learn anything. 2 of the 3 alive are enough
	await _table.vote(MONK, IMP, [MONK, SLAYER])
	await _table.next_phase(Phases.GAME_OVER)

	for side in _table.sides.size():
		assert_eq(_table.view(side).winner(), Winners.GOOD)
		assert_eq(_table.view(side).phase(), Phases.GAME_OVER)
		assert_eq(_table.view(side).grimoire()[0]["role_id"], Roles.IMP)
		assert_false(_table.view(side).player(_table.id(UNDERTAKER))["alive"])
