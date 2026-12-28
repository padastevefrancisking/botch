extends GutTest
## IT-TELL: GameManager.tell(form) gives a player info: the truth, or the Storyteller's pick when
## they're poisoned. Seats: 0 receiver (Townsfolk), 1 Minion, 2 and 3 Townsfolk. The count is the
## evil players among seats 1 to 3, which is 1.

var _players: Array[PlayerState]
## How many times the Storyteller was asked to fill in a form, and to choose.
var _filled := 0
var _chosen := 0


func before_each() -> void:
	_filled = 0
	_chosen = 0
	watch_signals(EventBus)
	_players = TestFixtures.start(
		TestFixtures.roles(
			[Teams.Kind.TOWNSFOLK, Teams.Kind.MINION, Teams.Kind.TOWNSFOLK, Teams.Kind.TOWNSFOLK]
		)
	)
	GameManager.storyteller = func(options: Array, _reason: StringName) -> Variant:
		_chosen += 1
		return options[0]


func after_each() -> void:
	GameManager.reset()


func _evil_count() -> CountForm:
	var among: Array[PlayerState] = [_players[1], _players[2], _players[3]]
	return CountForm.new(_players[0], AlignmentReveal.new(true), among)


## Tells [param form], with a Storyteller who answers [param count].
func _tell(form: CountForm, count: int) -> void:
	GameManager.form_filler = func(f: CountForm) -> void:
		_filled += 1
		f.pick(count)
	GameManager.tell(form)


func _told() -> CountInfo:
	return get_signal_parameters(EventBus, "info_told")[0] as CountInfo


func _poison_receiver() -> void:
	GameManager.add_status(_players[0], Statuses.POISONED)


func test_it_tell_01_healthy_player_gets_the_truth_without_asking() -> void:
	_tell(_evil_count(), 3)
	assert_eq(_filled, 0, "nothing to decide")
	assert_signal_emit_count(EventBus, "info_told", 1)
	assert_eq(_told().count, 1)


func test_it_tell_02_poisoned_player_gets_the_storytellers_pick() -> void:
	_poison_receiver()
	var form := _evil_count()
	assert_true(form.is_true(), "the Storyteller starts from the truth")
	_tell(form, 3)
	assert_eq(_filled, 1, "asked once")
	assert_eq(_chosen, 0, "and never through choose()")
	assert_eq(_told().count, 3)


func test_it_tell_03_poisoned_counts_stay_in_range() -> void:
	_poison_receiver()
	var form := _evil_count()
	var allowed := []
	for n in range(-1, 5):
		form.pick(n)
		if form.is_valid():
			allowed.append(n)
	assert_eq(allowed, [0, 1, 2, 3], "any count from 0 to the number of players counted")


func test_it_tell_04_invalid_pick_falls_back_to_the_truth() -> void:
	_poison_receiver()
	_tell(_evil_count(), 7)
	assert_push_error("Invalid form answer")
	assert_eq(_told().count, 1)


func test_it_tell_05_nothing_is_told_when_no_answer_is_possible() -> void:
	# A healthy player with nothing on offer: there's no true answer to give.
	var form := OneOfForm.new(_players[0], [] as Array[Reveal], 2)
	GameManager.form_filler = func(_f: InfoForm) -> void: _filled += 1
	GameManager.tell(form)
	assert_eq(_filled, 0)
	assert_signal_not_emitted(EventBus, "info_told")
