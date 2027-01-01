extends GutTest
## IT-ROLE: the Washerwoman and Investigator (BotC) ask about the right team. What they share
## with the Librarian is covered by IT-FORM and IT-LIB.

var _washerwoman := TestFixtures.role(
	Teams.Kind.TOWNSFOLK, Roles.WASHERWOMAN, WasherwomanAbility.new()
)
var _investigator := TestFixtures.role(
	Teams.Kind.TOWNSFOLK, Roles.INVESTIGATOR, InvestigatorAbility.new()
)
var _butler := TestFixtures.role(Teams.Kind.OUTSIDER, Roles.BUTLER)
var _poisoner := TestFixtures.role(Teams.Kind.MINION, Roles.POISONER)
var _imp := TestFixtures.role(Teams.Kind.DEMON, Roles.IMP)


func before_each() -> void:
	watch_signals(EventBus)


func after_each() -> void:
	GameManager.answers = null
	GameManager.reset()


## Starts a game with [param roles] and returns what seat 0 is told.
func _told_to_first(roles: Array[RoleDef]) -> Info:
	var players := TestFixtures.start(roles)
	players[0].ability.act([] as Array[PlayerState])
	return get_signal_parameters(EventBus, "info_told")[0]


func test_it_role_01_washerwoman_learns_a_townsfolk() -> void:
	var info := _told_to_first([_washerwoman, _imp, _poisoner, _investigator]) as OneOfInfo
	assert_eq(info.reveal.id(), Roles.INVESTIGATOR)
	assert_eq(TestFixtures.seats(info.among), [1, 3])


func test_it_role_02_investigator_learns_a_minion() -> void:
	var info := _told_to_first([_investigator, _imp, _washerwoman, _poisoner]) as OneOfInfo
	assert_eq(info.reveal.id(), Roles.POISONER)
	assert_eq(TestFixtures.seats(info.among), [1, 3])


func test_it_role_03_investigator_is_told_zero_if_no_one_looks_like_a_minion() -> void:
	# Possible in a legal game: the only Minion is a Spy who registers as good.
	var spy := TestFixtures.role(Teams.Kind.MINION, Roles.SPY, TestFixtures.register_as(_butler))
	var info := _told_to_first([_investigator, _washerwoman, spy, _imp]) as CountInfo
	assert_not_null(info, "told a CountInfo")
	assert_eq(info.count, 0)
	assert_eq(info.reveal.id(), Teams.get_id(Teams.Kind.MINION))


func test_it_role_04_the_only_townsfolk_learns_that_there_are_no_others() -> void:
	var players := TroubleBrewing.start(
		[Roles.WASHERWOMAN, Roles.DRUNK, Roles.BUTLER, Roles.BARON, Roles.IMP]
	)
	GameManager.answers = Answers.new([])
	players[0].ability.act([] as Array[PlayerState])
	assert_true(GameManager.answers.was_asked, "the Storyteller confirms it")
	assert_signal_emit_count(EventBus, "info_told", 1)
	if get_signal_emit_count(EventBus, "info_told") == 0:
		return

	var info := get_signal_parameters(EventBus, "info_told")[0] as CountInfo
	assert_not_null(info, "told a CountInfo")
	assert_eq(info.count, 0)
	assert_eq(info.reveal.id(), Teams.get_id(Teams.Kind.TOWNSFOLK))
