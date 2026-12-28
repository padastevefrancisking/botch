extends GutTest
## UT-BARON: the Baron (BotC) adds 2 Outsiders at setup, and each one replaces a Townsfolk.


func test_ut_baron_01_adds_two_outsiders_before_anyone_has_the_role() -> void:
	# Setup asks the role's own ability, which has no owner yet
	var ability := BaronAbility.new()
	assert_null(ability.me)
	assert_eq(ability.extra_outsiders(), 2)
	assert_eq(ImpAbility.new().extra_outsiders(), 0, "other roles leave the counts alone")


func test_ut_baron_02_every_game_size_has_enough_townsfolk_to_replace() -> void:
	var extra := BaronAbility.new().extra_outsiders()
	for count: int in Distribution.DISTRIBUTION_BY_PLAYER:
		var row: Dictionary = Distribution.DISTRIBUTION_BY_PLAYER[count]
		assert_gt(row[Distribution.TOWNSFOLK_KEY] - extra, 0, "%d players" % count)
