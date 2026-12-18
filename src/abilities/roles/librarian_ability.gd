class_name LibrarianAbility
extends Ability

## How many players the Librarian is shown: the real Outsider plus decoys.
const SHOWN := 2


func gives_info() -> bool:
	return true


func act(_targets: Array[PlayerState]) -> void:
	# Ask once which Outsider role and which players to show, then tell the Librarian
	# "No Outsiders" is always on offer to a hexed Librarian
	GameManager.tell_form(OneOfForm.new(me, Teams.Kind.OUTSIDER, SHOWN, true))
