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


func test_e2e_net_02_net_08_second_game_after_the_host_left() -> void:
	var service := FakeService.new()
	_table.new_transport = service.transport
	await _table.open(6)
	await _table.send(HOST, RequestKinds.RANDOM_ROLES)
	await _table.send(HOST, RequestKinds.START_GAME)
	await _table.confirm_all()
	await _table.next_phase(Phases.DAWN)

	_table.sides[HOST].leave_room()
	await _table.until_hosted_by(1, [2, 3, 4, 5, 6])
	await _table.send(1, RequestKinds.GIVE_STORYTELLER, {"member": _table.id(1)})
	var role_ids := [Roles.IMP, Roles.POISONER, Roles.MONK, Roles.UNDERTAKER, Roles.SLAYER]
	for i in role_ids.size():
		var data := {"member": _table.id(i + 2), "role": role_ids[i]}
		await _table.send(1, RequestKinds.ASSIGN_ROLE, data)
	await _table.send(1, RequestKinds.START_GAME)

	await _table.play_night({3: [4]})
	await _table.next_phase(Phases.DAWN)
	await _table.send(6, RequestKinds.CLAIM, {"target": _table.id(2)})
	for side in range(1, 7):
		assert_eq(_table.view(side).winner(), Winners.GOOD)
