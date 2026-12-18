class_name LibrarianAbility
extends Ability

## How many players the Librarian is shown: the real Outsider plus decoys.
const SHOWN := 2


func gives_info() -> bool:
	return true


func act(_targets: Array[PlayerState]) -> void:
	var outsider := TeamReveal.new(Teams.Kind.OUTSIDER)
	var candidates := GameManager.players.filter(
		func(p: PlayerState) -> bool: return p != me and outsider.matches(p, me)
	)
	if candidates.is_empty():
		GameManager.tell(CountInfo.measure(me, outsider))
		return

	var subject: PlayerState = GameManager.choose(candidates, ChoiceReasons.INFO_SUBJECT)
	var pool := GameManager.players.filter(
		func(p: PlayerState) -> bool: return p != me and p != subject
	)
	var decoys: Array[PlayerState] = []
	for _i in mini(SHOWN - 1, pool.size()):
		var decoy: PlayerState = GameManager.choose(pool, ChoiceReasons.INFO_DECOY)
		decoys.append(decoy)
		pool.erase(decoy)
	GameManager.tell(OneOfInfo.measure(me, RevealKinds.ROLE, subject, decoys, Teams.Kind.OUTSIDER))
