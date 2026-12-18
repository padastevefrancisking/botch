class_name InvestigatorAbility
extends Ability

## How many players the Investigator is shown: the real Minion plus decoys.
const SHOWN := 2


func gives_info() -> bool:
	return true


func act(_targets: Array[PlayerState]) -> void:
	# Ask once which Minion role and which players to show, then tell the Investigator
	GameManager.tell_form(OneOfForm.new(me, Teams.Kind.MINION, SHOWN))
