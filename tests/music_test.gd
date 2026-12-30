extends Node
## Headless test for the Music autoload: missing tracks are silent (no
## crash), tracks crossfade on the Music bus, asking for the playing track
## doesn't restart it, jingles don't loop, and the title screen and every
## Cinder Ward zone and the boss fight ask for the right track. Run:
##   godot --headless --path . res://tests/music_test.tscn

var failures: Array[String] = []


func _ready() -> void:
	StoryScene.openings = false
	Party.join(&"sakura")
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout


## Waits n physics and n drawn frames (zones change in _process, and a slow
## frame can run several physics steps).
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame


## A short silent wav made in code, so the test needs no music files.
func tone(secs: float) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.stereo = false
	var data := PackedByteArray()
	data.resize(int(secs * w.mix_rate) * 2)
	w.data = data
	return w


func killing_blow() -> HitInfo:
	# Down to the last hero, so the level brings them back at the checkpoint.
	for member: HeroData in Party.roster:
		Party.set_hp(member.id, 0)
	var hit := HitInfo.new()
	hit.damage = 9999
	hit.unblockable = true
	return hit


func _run() -> void:
	print("Music test")
	var tracks := [&"title_theme", &"cinder_street", &"cinder_yard", &"cinder_tunnel",
		&"cinder_rooftop", &"boss_escort", &"mission_clear"]

	# --- With no files at all -------------------------------------------
	for t in tracks:
		Music.add_track(t, null)
	Music.play(&"not_written_yet", 0.0)
	check(Music.current == &"not_written_yet", "a track with no file is still the current track")
	check(not Music.is_playing(), "...and plays silence instead of crashing")
	check(Music.active_player().bus == &"Music", "music plays on the Music bus")

	# --- Crossfades -----------------------------------------------------
	var a := tone(2.0)
	var b := tone(2.0)
	Music.add_track(&"test_a", a)
	Music.add_track(&"test_b", b)
	check(Music.has_track(&"test_a") and not Music.has_track(&"nope"), "has_track knows which tracks exist")
	Music.play(&"test_a", 0.0)
	var first := Music.active_player()
	check(first.playing and first.stream == a, "play() with no fade starts the track at once")
	check(absf(first.volume_db) < 0.1, "...at full volume")
	Music.play(&"test_a", 1.0)
	check(Music.active_player() == first and first.playing, "asking for the playing track doesn't restart it")
	Music.play(&"test_b", 0.2)
	var second := Music.active_player()
	check(second != first and second.stream == b and second.playing, "a new track starts on the other player")
	check(first.playing, "...while the old one fades out")
	await wait(0.4)
	check(not first.playing, "the old track stops after the crossfade")
	check(absf(second.volume_db) < 0.5, "the new track is at full volume after the crossfade")
	get_tree().paused = true
	Music.play(&"test_a", 0.1)
	await wait(0.3)
	check(Music.active_player().stream == a and not second.playing, "crossfades still finish while the game is paused")
	get_tree().paused = false
	Music.stop(0.1)
	await wait(0.3)
	check(Music.current == &"" and not Music.is_playing(), "stop() fades to silence")

	# Three changes in a row, quicker than the fades: only the last one is left.
	Music.play(&"test_a", 0.0)
	Music.play(&"test_b", 0.5)
	await wait(0.1)
	Music.stop(0.2)
	await wait(0.4)
	check(not first.playing and not second.playing, "stopping in the middle of a crossfade silences both tracks")

	# --- Borrowed tracks ----------------------------------------------------
	for t: StringName in Music.BORROWED:
		check(Music.has_track(t) and not Music.BORROWED.has(Music.BORROWED[t]), "%s has something to play" % t)
	var real := tone(2.0)
	Music.add_track(&"metro_hall", real)
	check(Music.find_stream(&"metro_hall") == real, "a track of its own wins over the borrowed one")
	Music.add_track(&"metro_hall", null)
	Music.play(&"ward7_rooftops", 0.0)
	var shared := Music.active_player()
	Music.play(&"ward7_high_roof", 0.0)
	check(Music.active_player() == shared and shared.playing, "two names sharing a song don't restart it")
	Music.stop(0.0)

	# --- Looping ----------------------------------------------------------
	var mp3 := AudioStreamMP3.new()
	Music._set_looping(mp3, true)
	check(mp3.loop, "ogg/mp3 tracks are set to loop")
	Music._set_looping(mp3, false)
	check(not mp3.loop and Music.PLAY_ONCE.has(&"mission_clear"), "jingles in PLAY_ONCE don't loop")
	var short := tone(0.1)
	Music.add_track(&"test_short", short)
	Music.play(&"test_short", 0.0)
	Music._on_finished(Music.active_player())
	check(Music.active_player().playing, "a wav track restarts when it ends")
	Music.stop(0.0)

	# --- Title screen ------------------------------------------------------
	for t in tracks:
		Music.add_track(t, tone(2.0))
	var title: TitleScreen = load("res://scenes/ui/title_screen.tscn").instantiate()
	add_child(title)
	await get_tree().process_frame
	check(Music.current == &"title_theme" and Music.is_playing(), "title screen plays title_theme")
	title.queue_free()
	Music.stop(0.0)

	# --- Cinder Ward zones and boss ------------------------------------------
	var level: CinderWardLevel = load("res://scenes/levels/cinder_ward.tscn").instantiate()
	add_child(level)
	level.get_node("Enemies").queue_free()
	var hero := level.hero
	hero.input = ScriptedInput.new()
	await frames(5)
	check(Music.current == &"cinder_street", "Noodle Street plays cinder_street")
	for step in [
			[2900.0, &"cinder_street", "Cinder Back-Alleys keeps cinder_street", 0.0],
			[4700.0, &"cinder_yard", "Transformer Yard", 0.0],
			[7300.0, &"cinder_yard", "Substation Core keeps cinder_yard", 0.0],
			[9500.0, &"cinder_tunnel", "Transit Tunnel", 50.0],
			[9900.0, &"cinder_tunnel", "Abandoned Platform keeps the tunnel track", 150.0]]:
		hero.global_position = Vector2(step[0], step[3])
		await frames(3)
		check(Music.current == step[1], "%s: %s" % [step[2], step[1]])
	# The way to the boss goes quiet. Falling there mustn't leave it that way.
	level._zone_index = -1
	level._update_progress()
	Music.stop(0.0)
	hero.take_hit(killing_blow())
	await wait(0.5)
	check(Music.current == &"", "the hush before the boss is silent")
	# The hero is back 1.5 s after falling, and the stand-in song lasts 2 s before it
	# starts over. Look in the middle of it: 3 s landed on the very moment it restarts.
	await wait(2.0)
	check(hero.hp > 0 and Music.current == level.zone_music and Music.is_playing(), "the music comes back after a fall in the hush")
	var boss := level.boss
	boss.introduced = true
	hero.global_position = Vector2(boss.trigger_x + 20.0, boss.floor_y)
	await frames(3)
	check(boss.phase == 1 and Music.current == &"boss_escort", "the boss fight plays boss_escort")
	boss.reset_fight()
	check(Music.current == &"cinder_tunnel", "a reset fight goes back to the zone's music")
	hero.global_position = Vector2(boss.trigger_x + 20.0, boss.floor_y)
	await frames(3)
	check(Music.current == &"boss_escort", "restarting the fight brings the boss music back")
	boss.phase = 3
	boss.beaten.emit()
	check(Music.current == &"cinder_tunnel", "beating the boss goes back to the zone's music")
	hero.global_position = Vector2(17660, -560)
	await frames(3)
	check(Music.current == &"cinder_rooftop", "Rooftop Crossing plays cinder_rooftop")
	hero.global_position = Vector2(19640, -560)
	await frames(3)
	check(Music.current == &"cinder_rooftop", "Relay Plaza keeps cinder_rooftop")
	level._on_relay_entered(hero)
	check(Music.current == &"mission_clear", "clearing the mission plays mission_clear")

	print("")
	if failures.is_empty():
		print("Music test passed")
		get_tree().quit(0)
	else:
		print("Music test FAILED (%d)" % failures.size())
		get_tree().quit(1)
