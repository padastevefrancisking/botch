class_name ImpAbility
extends Ability

## The Imp kills one player each night, except the first. If they kill themselves, a living Minion
## becomes the new Imp.

const TARGET := 1


func target_count() -> int:
	return self.TARGET


func can_target(_target: PlayerState) -> bool:
	return not _target.departed


func act(_target: Array[PlayerState]) -> void:
	# kill() already handles protection, the Soldier and the Mayor
	GameManager.kill(_target[0], self.me, DeathCauses.DEMON)


func connect_signals() -> void:
	self.listen(EventBus.player_died, _on_player_died)
	self.listen(EventBus.player_departed, _on_player_departed)


## Passes the role on. This runs before the win check, so the game doesn't end in between.
func _on_player_died(p_id: StringName, cause: StringName) -> void:
	# Don't check is_working here: the Imp is already dead, and the Scarlet Woman takes over even
	# if the Imp was poisoned
	if p_id != self.me.id:
		return

	# The Scarlet Woman comes first, however the Imp died
	var heir := _scarlet_woman()

	# Only the Imp kills with this cause, so they died to their own attack: they picked themselves,
	# or it was passed on to them from the Mayor
	if heir == null and cause == DeathCauses.DEMON:
		heir = _choose_minion()

	if heir != null:
		GameManager.change_role(heir, self.me.role)


## Only the Scarlet Woman takes over from an Imp who left. Other Minions need the Imp to kill
## themselves.
func _on_player_departed(p_id: StringName) -> void:
	# A dead Imp has already passed the role on, so there must not be a second one
	if p_id != self.me.id or not self.me.alive:
		return

	var heir := _scarlet_woman()
	if heir != null:
		GameManager.change_role(heir, self.me.role)


## The Scarlet Woman, if enough players are still alive for them to take over, or null.
func _scarlet_woman() -> PlayerState:
	return (GameManager.ask(HeirQuery.new(self.me)) as HeirQuery).heir


## The Storyteller's pick, or null if no Minion is left.
func _choose_minion() -> PlayerState:
	var minions := GameManager.players.filter(
		func(p: PlayerState) -> bool: return p.is_in_play() and p.role.team == Teams.Kind.MINION
	)
	return GameManager.choose(minions, ChoiceReasons.IMP_STARPASS, {"about": self.me.id})
