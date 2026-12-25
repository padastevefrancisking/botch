class_name DrunkAbility
extends Ability

## The Drunk is an Outsider who believes they are a Townsfolk. They act like that role, but nothing
## they do has an effect and what they learn may be false.

## Their own copy of the ability they think they have. It does nothing until [method believe].
var _believed := Ability.new()


## The Storyteller picks the Townsfolk they think they are. It can't be in play, or two players
## would claim the same role.
func prepare() -> void:
	var in_play := GameManager.players.map(func(p: PlayerState) -> StringName: return p.role.id)
	var options := GameManager.script_roles.filter(
		func(r: RoleDef) -> bool: return r.team == Teams.Kind.TOWNSFOLK and r.id not in in_play
	)
	believe(GameManager.choose(options, ChoiceReasons.DRUNK_FAKE_ROLE, {"about": self.me.id}))


## Makes the Drunk believe they are [param role]. Call it once, at setup.
func believe(role: RoleDef) -> void:
	self.me.shown_role = role

	# Replace whatever they believed before
	self._believed.stop_listening()
	self._believed = role.ability.duplicate()
	self._believed.me = self.me

	# Info roles need to hear about the game, such as an Undertaker learning of an execution. The
	# others must not, or a Drunk Virgin would really execute someone
	if self._believed.gives_info():
		self._believed.connect_signals()


func target_count() -> int:
	return self._believed.target_count()


func can_target(_target: PlayerState) -> bool:
	return self._believed.can_target(_target)


func gives_info() -> bool:
	return self._believed.gives_info()


func may_learn_false() -> bool:
	return true


func wakes() -> bool:
	return self._believed.wakes()


func act(_target: Array[PlayerState]) -> void:
	# A Drunk Monk or Slayer picks someone, but nothing happens
	if self._believed.gives_info():
		self._believed.act(_target)


func stop_listening() -> void:
	super()
	self._believed.stop_listening()
