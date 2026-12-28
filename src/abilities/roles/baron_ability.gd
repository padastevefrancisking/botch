class_name BaronAbility
extends Ability

## The Baron adds 2 Outsiders at setup, each replacing a Townsfolk. They do nothing after that.

const EXTRA_OUTSIDERS := 2


func extra_outsiders() -> int:
	return self.EXTRA_OUTSIDERS
