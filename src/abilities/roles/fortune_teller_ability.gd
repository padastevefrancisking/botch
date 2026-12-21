class_name FortuneTellerAbility
extends Ability

const TARGET := 2
var red_herring: PlayerState

func target_count() -> int:
	return self.TARGET

func gives_info() -> bool:
	return true

func act(_target: Array[PlayerState]) -> void:
	var demon := TeamReveal.new(Teams.Kind.DEMON)
	var form := YesNoForm.new(
		self.me,
		demon,
		_target
	)

	GameManager.tell(form)

func modify(_query: Query) -> void:
	var seen := _query as ApparentRoleQuery
	if seen == null or seen.viewer != self.me or seen.subject != self.red_herring:
		return

	seen.team = Teams.Kind.DEMON
