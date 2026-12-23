class_name SaintAbility
extends Ability

## The Saint's team loses if the Saint dies by execution.


func check_win(context: WinContext) -> StringName:
	# Only the Saint's own execution counts. Being killed any other way is harmless, and so is
	# executing a Saint who is already dead, because nobody dies
	var death := context as DeathContext
	if death == null or death.died != self.me or death.cause != DeathCauses.EXECUTION:
		return Winners.NONE

	return Winners.EVIL
