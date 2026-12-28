extends GutTest
## E2E-PLAY: whole games, using only the buttons on each person's screen. Side 0 is the host and the
## Storyteller, and the players are 1 Imp, 2 Poisoner, 3 Monk, 4 Undertaker, 5 Slayer.

const HOST := OnlineTable.HOST
const IMP := 1
const POISONER := 2
const MONK := 3
const UNDERTAKER := 4
const SLAYER := 5
const ROLE_IDS := [Roles.IMP, Roles.POISONER, Roles.MONK, Roles.UNDERTAKER, Roles.SLAYER]

var _table: OnlineTable
var _play: GameWindows


func before_each() -> void:
	_table = add_child_autofree(OnlineTable.new())
	_play = add_child_autofree(GameWindows.new())
	_play.table = _table
	await _table.open(ROLE_IDS.size())
	for i in ROLE_IDS.size():
		var data := {"member": _table.id(i + 1), "role": ROLE_IDS[i]}
		await _table.send(HOST, RequestKinds.ASSIGN_ROLE, data)
	for side in ROLE_IDS.size() + 1:
		_play.open(side)
	await _play.press(_play.windows[HOST].lobby.start_button)
	await _play.agree()
	# Everyone has read their role
	for side in range(1, ROLE_IDS.size() + 1):
		assert_true(_play.game(side).card.visible)
		await _play.press(_play.game(side).role_button)


func after_each() -> void:
	await _table.close()


func test_e2e_play_01_good_wins_by_execution() -> void:
	await _play.play_night({POISONER: [SLAYER]})
	await _play.next_until(Phases.NOMINATIONS)
	await _play.vote(IMP, UNDERTAKER, [IMP, POISONER])
	await _play.next_until(Phases.NIGHT)

	await _play.play_night({POISONER: [SLAYER], MONK: [UNDERTAKER], IMP: [SLAYER]})
	assert_false(_table.player(SLAYER).alive)
	await _play.next_until(Phases.NOMINATIONS)
	await _play.vote(MONK, IMP, [MONK, UNDERTAKER, SLAYER])
	assert_eq(_play.teller().next_button.text, "Execute P1")
	await _play.next()
	await _finish("Good wins!")


func test_e2e_play_02_evil_wins_at_night() -> void:
	await _play.play_night({POISONER: [SLAYER]})
	await _play.next_until(Phases.NOMINATIONS)
	await _play.vote(IMP, SLAYER, [IMP, POISONER, UNDERTAKER])
	await _play.next()
	assert_false(_table.player(SLAYER).alive)
	await _play.next_until(Phases.NIGHT)

	await _play.play_night({POISONER: [MONK], MONK: [UNDERTAKER], IMP: [UNDERTAKER]})
	assert_eq(_table.view(HOST).phase(), Phases.DAWN)
	await _play.next_until(Phases.NIGHT)
	await _play.play_night({POISONER: [MONK], MONK: [POISONER], IMP: [MONK]})
	await _finish("Evil wins!")


## Everyone reads who won, sees every role, and is back in the lobby.
func _finish(result: String) -> void:
	for side: int in _play.windows:
		assert_eq(_play.game(side).result_label.text, result)
	await _play.press(_play.teller().next_button)
	await _play.sure(HOST)
	for side: int in _play.windows:
		var token := _play.game(side).table.token(_table.id(UNDERTAKER))
		assert_eq(token.role_label.text, "Undertaker")
	await _play.press(_play.game(HOST).lobby_button)
	for side: int in _play.windows:
		assert_false(_table.sides[side].room.is_playing)
		assert_true(_play.windows[side].lobby.visible)
