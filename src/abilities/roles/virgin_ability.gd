class_name VirginAbility
extends Ability

## The first time the Virgin is nominated, a Townsfolk nominator is executed immediately.


func connect_signals() -> void:
	self.listen(EventBus.player_nominated, _on_player_nominated)


func _on_player_nominated(p_id: StringName, n_id: StringName) -> void:
	if p_id != self.me.id or self.me.has_status(Statuses.ABILITY_USED):
		return

	# The first nomination uses it up, whoever nominated and even if the Virgin is poisoned
	GameManager.add_status(self.me, Statuses.ABILITY_USED)
	if not GameManager.is_working(self.me):
		return

	# What the nominator registers as matters, so a Spy can be executed
	var nominator := GameManager.player_by_id(n_id)
	var townsfolk := TeamReveal.new(Teams.Kind.TOWNSFOLK)
	if townsfolk.matches(nominator, self.me):
		GameManager.execute(nominator)
