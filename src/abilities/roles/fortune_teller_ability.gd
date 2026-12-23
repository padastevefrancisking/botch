class_name FortuneTellerAbility
extends Ability

const TARGET := 2


func target_count() -> int:
	return self.TARGET


func can_target(_target: PlayerState) -> bool:
	return not _target.departed


func gives_info() -> bool:
	return true


func act(_target: Array[PlayerState]) -> void:
	var demon := TeamReveal.new(Teams.Kind.DEMON)
	var form := YesNoForm.new(self.me, demon, _target)

	GameManager.tell(form)


func modify(_query: Query) -> void:
	var seen := _query as ApparentRoleQuery
	if seen == null or seen.viewer != self.me:
		return

	if seen.subject.has_status(Statuses.RED_HERRING):
		seen.team = Teams.Kind.DEMON
