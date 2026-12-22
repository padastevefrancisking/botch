class_name DrunkAbility
extends Ability

var _believed := Ability.new()


func believe(role: RoleDef) -> void:
	self.me.shown_role = role
	self._believed.stop_listening()
	self._believed = role.ability.duplicate()
	self._believed.me = self.me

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


func works_when_dead() -> bool:
	return self._believed.works_when_dead()


func act(_target: Array[PlayerState]) -> void:
	# A Drunk Monk or Slayer picks someone, but nothing happens
	if self._believed.gives_info():
		self._believed.act(_target)


func stop_listening() -> void:
	super()
	self._believed.stop_listening()
