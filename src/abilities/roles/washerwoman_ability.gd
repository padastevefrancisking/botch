class_name WasherwomanAbility
extends Ability

## How many players the Washerwoman is shown: the real Townsfolk plus decoys.
const SHOWN := 2


func gives_info() -> bool:
	return true


func act(_targets: Array[PlayerState]) -> void:
	# Ask once which Townsfolk role and which players to show, then tell the Washerwoman
	GameManager.tell_form(OneOfForm.new(me, Teams.Kind.TOWNSFOLK, SHOWN))
