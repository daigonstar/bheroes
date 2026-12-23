extends Node
## Headless test of the sound effects: every event has a sound, the SFX
## volume setting reaches them, and the game actually plays them when things
## happen (jumping, landing, swinging, hitting, blocking, getting hurt, the
## equipment menu). Run:
##   godot --headless --path . res://tests/sfx_test.tscn

var failures: Array[String] = []
var heard: Array[StringName] = []
var input := ScriptedInput.new()


func _ready() -> void:
	StoryScene.openings = false
	Party.join(&"sakura")
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


## True if the event played since the last clear.
func heard_it(event: StringName) -> bool:
	return heard.has(event)


func _run() -> void:
	print("Sound effects test")
	Sfx.played.connect(func(e: StringName) -> void: heard.append(e))

	# Every event has a sound, and every placeholder belongs to an event.
	var missing: Array = []
	for event in Sfx.EVENTS:
		if not Sfx.has_sound(event):
			missing.append(event)
	check(missing.is_empty(), "every event has a sound file %s" % str(missing))
	var orphans: Array = []
	for f in DirAccess.get_files_at(Sfx.PLACEHOLDER_DIR):
		var name := f.trim_suffix(".import").get_basename()
		if not Sfx.EVENTS.has(StringName(name)):
			orphans.append(name)
	check(orphans.is_empty(), "every placeholder file is a known event %s" % str(orphans))
	check(String(Sfx.files_for(&"jump")[0]).begins_with(Sfx.DIR), "jump has a file in assets/sfx")

	# Playing, the anti-spam gap, unknown names.
	check(Sfx.play(&"ui_move"), "play() starts a sound")
	check(not Sfx.play(&"ui_move"), "the same sound can't stack in the same instant")
	check(not Sfx.play(&"no_such_sound"), "an unknown event is ignored")
	var voices := Sfx.get_children().filter(func(n: Node) -> bool: return n is AudioStreamPlayer)
	check(voices.size() == Sfx.VOICES and voices.all(func(p: AudioStreamPlayer) -> bool: return p.bus == Sfx.BUS), "all voices play on the SFX bus")
	check(voices.any(func(p: AudioStreamPlayer) -> bool: return p.playing), "a voice is playing")

	# The Options menu's sound volume controls the SFX bus.
	var bus := AudioServer.get_bus_index(Sfx.BUS)
	var old: int = Settings.sfx_volume
	Settings.sfx_volume = 0
	Settings.apply()
	check(AudioServer.is_bus_mute(bus), "sound volume 0 mutes sound effects")
	Settings.sfx_volume = Settings.STEPS
	Settings.apply()
	check(not AudioServer.is_bus_mute(bus) and is_equal_approx(AudioServer.get_bus_volume_db(bus), 0.0), "full sound volume plays them at full volume")
	Settings.sfx_volume = old
	Settings.apply()

	# In the game.
	var room: Node = load("res://scenes/rooms/test_room.tscn").instantiate()
	add_child(room)
	var hero: HeroController = room.get_node("Hero")
	hero.input = input
	var dummy: Trooper = room.get_node("Dummy")
	await frames(30)

	heard.clear()
	input.press(&"jump")
	await frames(10)
	input.release(&"jump")
	check(heard_it(&"jump"), "jumping plays jump")
	await frames(60)
	check(heard_it(&"land"), "landing plays land")

	heard.clear()
	hero.global_position = dummy.global_position + Vector2(-34, 0)
	hero.facing = 1
	await frames(5)
	input.tap(&"attack_light")
	await frames(20)
	check(heard_it(&"swing_light"), "a light attack plays swing_light")
	check(heard_it(&"hit_light") and heard_it(&"enemy_hit"), "hitting an enemy plays hit_light and enemy_hit")
	await frames(60)

	heard.clear()
	input.tap(&"dash")
	await frames(5)
	check(heard_it(&"flame_dash"), "Flame Dash plays flame_dash")
	await frames(60)

	heard.clear()
	var hit := HitInfo.new()
	hit.damage = 3
	hit.facing = -hero.facing
	input.press(&"guard")
	await frames(20)
	hero.take_hit(hit)
	check(heard_it(&"guard_block"), "a blocked hit plays guard_block")
	input.release(&"guard")
	await frames(30)
	hero._invulnerable = 0.0
	hit.facing = hero.facing  # from behind
	hero.take_hit(hit)
	check(heard_it(&"hero_hurt"), "getting hit plays hero_hurt")
	await frames(40)

	heard.clear()
	hero.respawn(hero.global_position)
	check(heard_it(&"heal"), "respawning at a checkpoint plays heal")

	heard.clear()
	var menu: Control = room.get_node("UI/EquipMenu")
	menu.open()
	menu.close()
	check(heard_it(&"menu_open") and heard_it(&"menu_close"), "the equipment menu plays menu_open and menu_close")
	await frames(5)

	# Let the sounds finish before quitting, so none is cut off mid-play.
	Sfx.stop_all()
	await frames(5)
	print("%d failure(s)" % failures.size())
	get_tree().quit(1 if failures.size() > 0 else 0)
