class_name LibrarianAbility
extends Ability

## The Librarian learns that one of two players is a particular Outsider, or that none are in play.
## First night only.

## How many players the Librarian is shown: the real Outsider plus decoys.
const SHOWN := 2


func gives_info() -> bool:
	return true


func act(_targets: Array[PlayerState]) -> void:
	var outsiders := TeamReveal.new(Teams.Kind.OUTSIDER)
	var form := OneOfForm.new(
		self.me, self.role_reveals(Teams.Kind.OUTSIDER), self.SHOWN, outsiders
	)

	GameManager.tell(form)


## Every role on the script from [param team], except the one this player thinks they have.
func role_reveals(team: Teams.Kind) -> Array[Reveal]:
	var out: Array[Reveal] = []
	for role in GameManager.script_roles:
		if role.team == team and role.id != self.me.shown_role.id:
			out.append(RoleReveal.new(role.id))
	return out
