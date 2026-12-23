class_name TroubleBrewing
extends RefCounted
## The real Trouble Brewing (BotC) roles with their real abilities, for tests about how roles
## affect each other. No `test_` prefix, so GUT does not run it.

const _T := Teams.Kind.TOWNSFOLK
const _O := Teams.Kind.OUTSIDER
const _M := Teams.Kind.MINION
const _D := Teams.Kind.DEMON


## All 22 roles, in the order of [constant Roles.ALL].
static func script_roles() -> Array[RoleDef]:
	return [
		TestFixtures.role(_T, Roles.WASHERWOMAN, WasherwomanAbility.new()),
		TestFixtures.role(_T, Roles.LIBRARIAN, LibrarianAbility.new()),
		TestFixtures.role(_T, Roles.INVESTIGATOR, InvestigatorAbility.new()),
		TestFixtures.role(_T, Roles.CHEF, ChefAbility.new()),
		TestFixtures.role(_T, Roles.EMPATH, EmpathAbility.new()),
		TestFixtures.role(_T, Roles.FORTUNE_TELLER, FortuneTellerAbility.new()),
		TestFixtures.role(_T, Roles.UNDERTAKER, UndertakerAbility.new()),
		TestFixtures.role(_T, Roles.MONK, MonkAbility.new()),
		TestFixtures.role(_T, Roles.RAVENKEEPER, RavenkeeperAbility.new()),
		TestFixtures.role(_T, Roles.VIRGIN, VirginAbility.new()),
		TestFixtures.role(_T, Roles.SLAYER, SlayerAbility.new()),
		TestFixtures.role(_T, Roles.SOLDIER, SoldierAbility.new()),
		TestFixtures.role(_T, Roles.MAYOR, MayorAbility.new()),
		TestFixtures.role(_O, Roles.BUTLER, ButlerAbility.new()),
		TestFixtures.role(_O, Roles.DRUNK, DrunkAbility.new()),
		TestFixtures.role(_O, Roles.RECLUSE, RecluseAbility.new()),
		TestFixtures.role(_O, Roles.SAINT, SaintAbility.new()),
		TestFixtures.role(_M, Roles.POISONER, PoisonerAbility.new()),
		TestFixtures.role(_M, Roles.SPY, SpyAbility.new()),
		TestFixtures.role(_M, Roles.SCARLET_WOMAN, ScarletWomanAbility.new()),
		TestFixtures.role(_M, Roles.BARON, BaronAbility.new()),
		TestFixtures.role(_D, Roles.IMP, ImpAbility.new()),
	]


## Starts a game with [param role_ids] in seat order. The script is all 22 roles.
static func start(role_ids: Array[StringName]) -> Array[PlayerState]:
	var script := script_roles()
	var roles: Array[RoleDef] = []
	for id in role_ids:
		roles.append(script[Roles.ALL.find(id)])
	GameManager.setup(roles, script)
	return GameManager.players


## The Storyteller answers each [ChoiceReasons] id in [param answers] with a list: one entry per
## question, repeating the last. An entry is a role id or a player. Anything else gets the default.
static func answer(answers: Dictionary) -> void:
	var asked := {}
	GameManager.storyteller = func(options: Array, reason: StringName) -> Variant:
		if not answers.has(reason):
			return options[0] if not options.is_empty() else null

		var list: Array = answers[reason]
		var turn: int = asked.get(reason, 0)
		asked[reason] = turn + 1

		var wanted: Variant = list[mini(turn, list.size() - 1)]
		if wanted is PlayerState:
			return wanted
		return options.filter(func(r: RoleDef) -> bool: return r.id == wanted).front()
