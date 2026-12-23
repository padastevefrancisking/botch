class_name InvestigatorAbility
extends Ability

## The Investigator learns that one of two players is a particular Minion, or that none can be
## seen. First night only.

## How many players the Investigator is shown: the real Minion plus decoys.
const SHOWN := 2


func gives_info() -> bool:
	return true


func act(_targets: Array[PlayerState]) -> void:
	var minions := TeamReveal.new(Teams.Kind.MINION)
	var form := OneOfForm.new(self.me, self.role_reveals(Teams.Kind.MINION), self.SHOWN, minions)

	GameManager.tell(form)


## Every role on the script from [param team], except the one this player thinks they have.
func role_reveals(team: Teams.Kind) -> Array[Reveal]:
	var out: Array[Reveal] = []
	for role in GameManager.script_roles:
		if role.team == team and role.id != self.me.shown_role.id:
			out.append(RoleReveal.new(role.id))
	return out
