extends GutTest
## IT-MUSIC, IT-SOUND: the music of each phase (PLAY-20) and the sounds of the big moments
## (PLAY-21), which never give away a secret (PLAY-22). Also how loud the music is (PLAY-23).
## Side 0 is the host and the Storyteller.

const HOST := OnlineTable.HOST
const IMP := 1
const POISONER := 2
const EMPATH := 3
const SLAYER := 4
const CHEF := 5
const ROLE_IDS := [Roles.IMP, Roles.POISONER, Roles.EMPATH, Roles.SLAYER, Roles.CHEF]

var _table: OnlineTable
var _play: GameWindows
var _service: FakeService


func before_each() -> void:
	_table = add_child_autofree(OnlineTable.new())
	_play = add_child_autofree(GameWindows.new())
	_play.table = _table
	_service = FakeService.new()
	_table.new_transport = _service.transport


func after_each() -> void:
	await _table.close()


func test_it_music_01_play_20_each_phase_has_its_music() -> void:
	await _start()
	var music := _open(SLAYER)
	assert_eq(_playing(music), [music.night], "the first night")
	var silence := []
	var expected := {
		Phases.DAWN: silence,
		Phases.TALKS: [music.talks],
		Phases.DISCUSSION: [music.debate],
		Phases.NOMINATIONS: [music.debate],
	}
	for phase: StringName in expected:
		await _table.next_phase(phase)
		await _fade()
		assert_eq(_playing(music), expected[phase], phase)
	await _table.vote(SLAYER, CHEF, [IMP, POISONER, SLAYER])
	await _table.next_phase(Phases.EXECUTION)
	await _fade()
	assert_eq(_playing(music), silence, "an execution")
	await _table.next_phase(Phases.DUSK)
	await _fade()
	assert_eq(_playing(music), silence, "dusk")
	await _table.next_phase(Phases.NIGHT)
	assert_eq(_playing(music), [music.night])


func test_it_music_02_play_20_never_the_same_track_twice() -> void:
	var mood := _mood(3)
	var heard := []
	mood.begin()
	for i in 12:
		var track := mood.track
		heard.append(track)
		assert_true(mood.playing)
		await wait_for_signal(mood.finished, 2.0)
		assert_false(mood.playing, "a pause first")
		await _table.until(func() -> bool: return mood.playing)
		assert_ne(mood.track, track)
	# Each one has its turn before any comes back
	for i in range(0, 12, 3):
		for track in mood.tracks:
			assert_has(heard.slice(i, i + 3), track)


func test_it_music_03_play_20_a_vote_is_silent() -> void:
	await _start()
	var music := _open(SLAYER)
	await _table.next_phase(Phases.DISCUSSION)
	var track := music.debate.track
	await _table.next_phase(Phases.NOMINATIONS)
	await _fade()
	assert_eq(music.debate.track, track, "it goes on")
	await _table.act(SLAYER, RequestKinds.NOMINATE, {"target": _table.id(CHEF)})
	assert_eq(_table.view(SLAYER).phase(), Phases.VOTING)
	await _fade()
	assert_eq(_playing(music), [])
	var position := music.debate.get_playback_position()
	assert_gt(position, 0.5)

	await _table.send(HOST, RequestKinds.NEXT_PHASE)
	assert_eq(_table.view(SLAYER).phase(), Phases.NOMINATIONS)
	assert_eq(_playing(music), [music.debate])
	assert_eq(music.debate.track, track)
	assert_almost_eq(music.debate.get_playback_position(), position, 0.5, "where it stopped")


func test_it_music_04_play_22_the_night_tells_no_secret() -> void:
	await _start()
	var sides := [HOST, IMP, POISONER, EMPATH]
	for side: int in sides:
		_open(side)
	await _table.next_phase(Phases.NIGHT)
	await wait_seconds(_music(HOST).night.fade_in + 0.2)
	var tracks := sides.map(func(s: int) -> MusicTrack: return _music(s).night.track)
	var volumes := sides.map(func(s: int) -> float: return _music(s).night.volume_db)
	await _table.play_night({POISONER: [CHEF], IMP: [EMPATH]})
	assert_false(_table.player(EMPATH).alive)
	for i in sides.size():
		var music := _music(sides[i])
		assert_eq(_playing(music), [music.night])
		assert_eq(music.night.track, tracks[i])
		assert_eq(music.night.volume_db, volumes[i])


func test_it_music_05_net_11_returning_to_the_music() -> void:
	await _start()
	_open(SLAYER)
	await _table.next_phase(Phases.TALKS)
	await _table.drop(SLAYER)
	await _table.bring_back(SLAYER)
	assert_true(_play.game(SLAYER).visible)
	await _fade()
	assert_eq(_playing(_music(SLAYER)), [_music(SLAYER).talks])


func test_it_music_06_menu_02_the_music_ends_with_the_game() -> void:
	await _start()
	_open(SLAYER)
	_open(CHEF)
	await _table.next_phase(Phases.TALKS)
	_table.sides[SLAYER].leave_room()
	await _table.until(func() -> bool: return _play.windows[SLAYER].menu.visible)
	await _fade()
	assert_eq(_playing(_music(SLAYER)), [])
	assert_true(_play.windows[SLAYER].music.playing, "the main menu")

	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	await _table.send(HOST, RequestKinds.BACK_TO_LOBBY)
	assert_true(_play.windows[CHEF].lobby.visible)
	# Longer than good or evil wait for the sound of who won
	await wait_seconds(_music(CHEF).evil.delay + 1.0)
	assert_eq(_playing(_music(CHEF)), [])
	assert_true(_play.windows[CHEF].music.playing, "the lobby")


func test_it_music_07_menu_02_music_turned_off() -> void:
	await _start()
	var music := _open(SLAYER)
	var settings := _play.windows[SLAYER].settings_panel
	settings.music_slider.value = 0.0
	for mood in music.moods():
		assert_eq(mood.bus, AudioBuses.MUSIC)
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(AudioBuses.MUSIC)))
	assert_false(AudioServer.is_bus_mute(AudioServer.get_bus_index(AudioBuses.SOUNDS)))
	settings.music_slider.value = 100.0


func test_it_music_08_play_20_each_side_has_its_own_music() -> void:
	for winner: StringName in [Winners.GOOD, Winners.EVIL]:
		if winner == Winners.GOOD:
			await _start()
		else:
			await _table.start_game(ROLE_IDS)
		var music := _open(SLAYER) if winner == Winners.GOOD else _music(SLAYER)
		await _table.next_phase(Phases.TALKS)
		await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": winner})
		await _fade()
		var wanted := music.good if winner == Winners.GOOD else music.evil
		await wait_seconds(wanted.delay)
		await _table.until(func() -> bool: return wanted.playing)
		assert_eq(_playing(music), [wanted])
		# It goes on while the roles are shown
		await _table.send(HOST, RequestKinds.REVEAL_ROLES)
		assert_eq(_playing(music), [wanted])
		await _table.send(HOST, RequestKinds.BACK_TO_LOBBY)
		await _fade()
		assert_eq(_playing(music), [])
		assert_true(_play.windows[SLAYER].music.playing)


func test_it_music_09_play_23_the_talks_are_the_quietest() -> void:
	await _start()
	var music := _open(SLAYER)
	assert_lt(music.talks.loudness_db, music.debate.loudness_db)
	assert_lt(music.debate.loudness_db, music.night.loudness_db)
	assert_lt(music.night.loudness_db, music.good.loudness_db)
	assert_eq(music.good.loudness_db, music.evil.loudness_db)
	# And that is how loud a track plays
	await _table.next_phase(Phases.TALKS)
	await wait_seconds(music.talks.fade_in + 0.2)
	var wanted := music.talks.track.volume_db + music.talks.loudness_db
	assert_almost_eq(music.talks.volume_db, wanted, 0.1)


func test_it_music_10_play_20_ending_during_a_vote() -> void:
	await _start()
	var music := _open(SLAYER)
	await _table.next_phase(Phases.NOMINATIONS)
	await _table.act(SLAYER, RequestKinds.NOMINATE, {"target": _table.id(CHEF)})
	await _fade()
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	await wait_seconds(music.evil.delay)
	await _table.until(func() -> bool: return music.evil.playing)
	assert_eq(_playing(music), [music.evil])
	assert_false(music.debate.stream_paused, "it's over, and doesn't wait for the vote")


func test_it_music_11_play_20_tracks_fade_at_their_end() -> void:
	var mood := _mood(1)
	mood.fade_out = 0.2
	mood.begin()
	await wait_seconds(0.1)
	var full := mood.volume_linear
	await wait_for_signal(mood.finished, 2.0)
	assert_lt(mood.volume_linear, full * 0.5)
	await _table.until(func() -> bool: return mood.playing)
	await wait_seconds(0.1)
	assert_almost_eq(mood.volume_linear, full, 0.05, "and back for the next one")


func test_it_sound_13_play_21_bells_at_dawn_and_dusk() -> void:
	await _start()
	_open_all()
	await _table.next_phase(Phases.DAWN)
	_everyone_heard(["Dawn"])
	for phase: StringName in [Phases.TALKS, Phases.DISCUSSION, Phases.NOMINATIONS]:
		await _table.next_phase(phase)
		_everyone_heard([])
	await _table.next_phase(Phases.DUSK)
	_everyone_heard(["Dusk"])
	await _table.next_phase(Phases.NIGHT)
	_everyone_heard([])


func test_it_sound_14_play_21_an_execution() -> void:
	# The Virgin sits where the Chef does in the other tests
	await _start([Roles.IMP, Roles.POISONER, Roles.EMPATH, Roles.SLAYER, Roles.VIRGIN])
	_open_all()
	await _table.vote(SLAYER, EMPATH, [IMP, POISONER, SLAYER])
	_hear_all()
	await _table.next_phase(Phases.EXECUTION)
	_everyone_heard(["Execution"])
	await _table.next_phase(Phases.DUSK)
	_everyone_heard(["Dusk"])

	await _table.next_phase(Phases.NOMINATIONS)
	_hear_all()
	await _table.act(SLAYER, RequestKinds.NOMINATE, {"target": _table.id(CHEF)})
	assert_false(_table.player(SLAYER).alive)
	_everyone_heard(["Execution"])
	await _table.next_phase(Phases.DUSK)
	_everyone_heard(["Dusk"])


func test_it_sound_15_play_21_each_side_has_its_own_end() -> void:
	await _start()
	_open_all()
	await _table.vote(SLAYER, IMP, [POISONER, EMPATH, SLAYER])
	_hear_all()
	await _table.next_phase(Phases.EXECUTION)
	assert_eq(_table.view(SLAYER).winner(), Winners.GOOD)
	_everyone_heard(["GoodWins"])
	await _table.send(HOST, RequestKinds.BACK_TO_LOBBY)

	# Evil wins by an execution too, with two players left alive
	await _table.start_game(ROLE_IDS)
	await _table.vote(SLAYER, CHEF, [IMP, POISONER, SLAYER])
	await _table.next_phase(Phases.NIGHT)
	await _table.play_night({POISONER: [SLAYER], IMP: [EMPATH]})
	await _table.vote(IMP, SLAYER, [IMP, POISONER])
	_hear_all()
	await _table.next_phase(Phases.EXECUTION)
	assert_eq(_table.view(SLAYER).winner(), Winners.EVIL)
	_everyone_heard(["EvilWins"])


func test_it_sound_16_st_13_undo_rings_no_bell() -> void:
	await _start()
	_open_all()
	await _table.next_phase(Phases.TALKS)
	_hear_all()
	await _table.send(HOST, RequestKinds.UNDO)
	assert_eq(_table.view(SLAYER).phase(), Phases.DAWN)
	_everyone_heard([])
	await _table.next_phase(Phases.DUSK)
	_everyone_heard(["Dusk"])

	await _table.next_phase(Phases.NIGHT)
	await _table.send(HOST, RequestKinds.UNDO)
	assert_eq(_table.view(SLAYER).phase(), Phases.DUSK)
	_everyone_heard([])
	await _table.next_phase(Phases.DAWN)
	_everyone_heard(["Dawn"])


func test_it_sound_17_net_11_returning_rings_no_bell() -> void:
	await _start()
	_open(SLAYER)
	await _table.next_phase(Phases.DAWN)
	await _return()
	assert_eq(_play.heard(SLAYER), [], "dawn")
	await _table.vote(SLAYER, CHEF, [IMP, POISONER, SLAYER])
	await _table.next_phase(Phases.EXECUTION)
	await _return()
	assert_eq(_play.heard(SLAYER), [], "an execution")
	await _table.next_phase(Phases.DUSK)
	assert_eq(_play.heard(SLAYER), ["Dusk"], "but this is new")


func test_it_sound_18_play_22_the_bell_tells_no_secret() -> void:
	await _start()
	_open_all()
	# Somebody dies in the first of these nights, and nobody in the second
	for poisoned: int in [CHEF, IMP]:
		await _table.next_phase(Phases.NIGHT)
		var living := _living()
		await _table.play_night({POISONER: [poisoned], IMP: [EMPATH if poisoned == CHEF else CHEF]})
		_hear_all()
		await _table.next_phase(Phases.DAWN)
		assert_eq(_living(), living - 1 if poisoned == CHEF else living)
		_everyone_heard(["Dawn"])


func test_it_sound_19_play_21_the_end_stops_in_the_lobby() -> void:
	await _start()
	_open(SLAYER)
	await _table.next_phase(Phases.TALKS)
	await _table.send(HOST, RequestKinds.DECLARE_WINNER, {"winner": Winners.EVIL})
	assert_true(_play.game(SLAYER).sounds.evil_wins.playing)
	await _table.send(HOST, RequestKinds.BACK_TO_LOBBY)
	assert_eq(_play.heard(SLAYER), [])


func _start(role_ids := ROLE_IDS) -> void:
	await _table.open(role_ids.size())
	await _table.start_game(role_ids)


func _open_all() -> void:
	for side in _table.sides.size():
		_open(side)


## Forgets every sound so far.
func _hear_all() -> void:
	for side: int in _play.windows:
		_play.heard(side)


func _everyone_heard(expected: Array) -> void:
	for side: int in _play.windows:
		assert_eq(_play.heard(side), expected, "side %d" % side)


## The Slayer drops and returns.
func _return() -> void:
	await _table.drop(SLAYER)
	_play.heard(SLAYER)
	await _table.bring_back(SLAYER)
	assert_true(_play.game(SLAYER).visible)


func _living() -> int:
	return GameManager.players.filter(func(p: PlayerState) -> bool: return p.alive).size()


func _open(side: int) -> GameMusic:
	return _play.open(side).music


func _music(side: int) -> GameMusic:
	return _play.game(side).music


## What can be heard, or will be once it has faded in.
func _playing(music: GameMusic) -> Array:
	return music.moods().filter(
		func(m: MusicMood) -> bool: return m.playing and not m.stream_paused
	)


## Until the music before is gone.
func _fade() -> void:
	await wait_seconds(1.7)


## With [param count] tracks of less than half a second.
func _mood(count: int) -> MusicMood:
	var mood := MusicMood.new()
	mood.fade_in = 0.01
	mood.fade_out = 0.01
	mood.gap = 0.1
	var silence := PackedByteArray()
	silence.resize(3200)
	for i in count:
		var track := MusicTrack.new()
		var wave := AudioStreamWAV.new()
		wave.mix_rate = 8000
		wave.data = silence
		track.stream = wave
		mood.tracks.append(track)
	add_child_autofree(mood)
	return mood
