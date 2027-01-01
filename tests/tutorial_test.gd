extends Node
## The start of a new game: the prologue film and how it is skipped, then every
## tutorial lesson in Noodle Street: it comes up when it's useful, goes away
## once the hero does it, and stays away. Run:
##   godot --headless --path . --fixed-fps 60 res://tests/tutorial_test.tscn

const LEVEL := "res://scenes/levels/cinder_ward.tscn"

var failures := 0
var level: CinderWardLevel
var hero: HeroController
var guide: LessonGuide
var input := ScriptedInput.new()


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Waits until something is true, for at most `seconds`.
func until(what: Callable, seconds := 5.0) -> bool:
	for i in int(seconds * 60.0):
		if what.call():
			return true
		await get_tree().physics_frame
	return what.call()


func press_pause() -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = &"pause"
		event.pressed = down
		Input.parse_input_event(event)
		await frames(2)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Settings.hints = true
	Party.start_over()
	level = load(LEVEL).instantiate()
	add_child(level)
	hero = level.get_node("Hero")
	guide = level.get_node("Stage/Lessons")
	await _prologue()
	await _lessons()
	await _legend_and_hints()
	level.queue_free()
	Sfx.stop_all()
	Music.stop(0.0)
	await frames(20)
	print("tutorial_test: %s" % ("all good" if failures == 0 else "%d failed" % failures))
	get_tree().quit(1 if failures else 0)


func _prologue() -> void:
	print("The prologue")
	var opening := level.get_node("Stage/Story/Opening") as StoryScene
	check(await until(func() -> bool: return not opening.find_children("*", "StoryFilm", true, false).is_empty()), "a new game starts with the film")
	var film := opening.find_children("*", "StoryFilm", true, false)[0] as StoryFilm
	check(film.shots.size() >= 12, "every ward has a shot (%d shots)" % film.shots.size())
	for shot in film.shots:
		for path in shot.files():
			check(ResourceLoader.exists(path), "%s: %s is there" % [shot.name, path.get_file()])
		check(shot.picture != null or (shot.place != "" and shot.environment != null), "%s has something to show" % shot.name)
		for entry in shot.people:
			check(StoryScene.sheet_path(entry.get_slice(" ", 0)) != "", "%s: there is a sheet for %s" % [shot.name, entry])
	check(await until(func() -> bool: return film.shot != null and StoryCaption.talking(get_tree())), "somebody is talking")
	check(get_tree().root.disable_3d and not (level.get_node("Rain") as CanvasLayer).visible, "the ward behind it is off")
	# Put every shot up once, the way the film does.
	for shot in film.shots:
		await film.still(shot, 1.0)
	check(film._extras.size() > 0, "the last shot has people in it")
	check(film._set.steady, "its sets hold still for the slow camera")
	var bare := PackedStringArray()
	for folder in DirAccess.get_directories_at("res://assets/textures"):
		for file in DirAccess.get_files_at("res://assets/textures/" + folder):
			if file.ends_with(".png.import"):
				var how := ConfigFile.new()
				how.load("res://assets/textures/%s/%s" % [folder, file])
				if not how.get_value("params", "mipmaps/generate", false):
					bare.append(file.trim_suffix(".import"))
	check(bare.is_empty(), "every 3D texture has mipmaps, so nothing sparkles %s" % bare)
	await press_pause()
	check(await until(func() -> bool: return not opening.find_child("Prologue", true, false)), "Esc skips the film")
	check(opening.playing and not opening.skipped, "and only the film: Renji's scene carries on")
	check(not get_tree().root.disable_3d and (level.get_node("Rain") as CanvasLayer).visible, "the ward is back")
	check(guide.current == null, "no prompts during a scene")
	await frames(60)
	await press_pause()
	check(await until(func() -> bool: return not StoryScene.showing), "Esc again skips the rest")
	check(Music.current == &"cinder_street", "the street's own music plays (%s)" % Music.current)


## Stand somewhere and wait for a lesson.
func at(x: float, y: float, what: String, why: String) -> void:
	hero.global_position = Vector2(x, y)
	hero.velocity = Vector2.ZERO
	await frames(3)
	check(await until(func() -> bool: return guide.current != null and guide.current.teaches == what, 4.0),
			"%s (%s, got %s)" % [why, what, guide.current.teaches if guide.current else "nothing"])


func did(what: String) -> void:
	check(await until(func() -> bool: return LessonGuide.learned(what)), "...and doing it ticks it off (%s)" % what)
	await frames(2)
	check(guide.current == null or guide.current.teaches != what, "...and it doesn't come back")


func only(enemy: String) -> Enemy:
	var found: Enemy
	for node in level.get_node("Enemies").get_children():
		var on := String(node.name) == enemy
		node.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
		if on:
			found = node as Enemy
		elif node is Enemy:
			(node as Enemy).state = Enemy.State.IDLE
	return found


func _lessons() -> void:
	print("Lessons")
	hero.input = input
	only("")
	for node in find_children("*", "StoryBeat", true, false):
		(node as StoryBeat).done = true
	await at(400, 0, "move", "first, how to move")
	check(not guide.shows_control("DODGE") and guide.shows_control("MOVE"), "the row at the bottom starts small")
	input.axis = -1.0
	await did("move")
	input.axis = 0.0
	await frames(20)
	await at(640, 0, "jump", "the crate")
	input.tap(&"jump")
	await did("jump")
	await frames(60)

	var trooper := only("StreetTrooper1")
	await at(trooper.global_position.x - 60, 0, "light", "the first trooper")
	hero._invulnerable = 999.0
	hero.facing = 1
	for i in 12:
		if LessonGuide.learned("light"):
			break
		hero.global_position.x = trooper.global_position.x - 40.0
		hero.facing = 1
		input.tap(&"attack_light")
		await frames(16)
	await did("light")

	only("StreetDrone1")
	await at(1100, 0, "heavy", "the drone")
	guide.learn("heavy")
	# Its shot is the first one most players see: what the prompt says has to be true.
	hero._invulnerable = 0.0
	Party.mark(&"lesson/dodge")
	check(await until(func() -> bool: return guide.current != null and guide.current.teaches == "crouch", 12.0), "the drone's shot (crouch)")
	var before := hero.hp
	input.press(&"move_down")
	await frames(120)
	check(hero.hp == before, "...and it goes over")
	input.release(&"move_down")
	await frames(20)  # back on their feet, or it counts as learned again
	Party.keepsakes.erase(&"lesson/dodge")
	Party.keepsakes.erase(&"lesson/crouch")
	guide._slowed.clear()

	only("StreetTrooper2")
	hero._invulnerable = 0.0
	hero.global_position = Vector2(1200, 0)
	check(await until(func() -> bool: return guide.current != null and guide.current.teaches == "dodge", 12.0), "the first rifle shot (dodge)")
	await frames(1)
	await get_tree().process_frame
	check(Engine.time_scale < 0.9, "time slows down for it (%.2f)" % Engine.time_scale)
	input.tap(&"dodge")
	await did("dodge")
	await frames(4)
	check(await until(func() -> bool: return is_equal_approx(Engine.time_scale, 1.0)), "and speeds up again")
	check(await until(func() -> bool: return guide.current != null and guide.current.teaches == "crouch", 12.0), "the next rifle shot (crouch)")
	var hp := hero.hp
	input.press(&"move_down")
	await did("crouch")
	await frames(50)
	check(hero.hp == hp, "...and the shot goes over")
	input.release(&"move_down")
	check(await until(func() -> bool: return is_equal_approx(Engine.time_scale, 1.0)), "time is back to normal again")

	only("MarketTrooper1")
	hero._invulnerable = 999.0
	await at(1690, 0, "shield", "a shield")
	guide.learn("shield")
	only("MarketRiot1")
	await at(2360, 0, "guard", "the riot trooper swings")
	input.press(&"guard")
	await did("guard")
	input.release(&"guard")
	check(await until(func() -> bool: return is_equal_approx(Engine.time_scale, 1.0)), "time is back to normal")

	only("")
	await at(1200, -262, "drop", "the skybridge")
	input.press(&"move_down")
	input.tap(&"jump")
	await did("drop")
	input.release(&"move_down")
	hero.hp = 20
	Party.set(&"quick_item", &"ember_tonic")
	if Party.count_of(&"ember_tonic") == 0:
		Party.add_supply(&"ember_tonic", 1)
	await at(2200, 0, "item", "hurt, with something to eat")
	guide.learn("item")
	await _gear()
	await at(2700, 0, "map", "a quiet corner")
	guide.learn("map")
	await at(3080, 0, "gate", "the gate")
	hero.facing = 1
	input.tap(&"dash")
	await did("gate")


## Pick something up, open the menu, put it on with one press.
func _gear() -> void:
	hero.global_position = Vector2(2200, 0)
	var visor := preload("res://scenes/items/item_pickup.tscn").instantiate() as ItemPickup
	visor.item_id = &"runner_visor"
	visor.position = Vector2(2200, 0)
	level.add_child(visor)
	check(await until(func() -> bool: return Party.owned.has(&"runner_visor")), "touching gear picks it up")
	await at(2200, 0, "gear", "gear waiting in the bag")
	await press_pause()
	var menu := level.find_children("*", "PauseMenu", true, false)[0] as PauseMenu
	check(menu.is_open and menu.gear.visible and menu.gear.choosing and menu.gear.options[menu.gear.option_index].id == &"runner_visor", "the menu opens on what was found")
	check(menu.gear.help_line() != "", "and says what to do")
	menu.gear.choose()
	check(Party.equipped(&"renji", &"head") == Party.get_item(&"runner_visor") and Party.fresh.is_empty(), "one press puts it on")
	menu.close()
	await until(func() -> bool: return not get_tree().paused)
	await did("gear")
	await until(func() -> bool: return hero.state == HeroController.State.MOVE)  # done bending down


func _legend_and_hints() -> void:
	print("Afterwards")
	check(not guide.shows_control("SUPER"), "the super isn't on the row yet")
	hero.global_position = Vector2(3500, 0)
	await frames(5)
	check(LessonGuide.learned("done") and guide.shows_control("SUPER"), "past the gate, the whole row shows")
	Party.start_over()
	hero.global_position = Vector2(400, 0)
	Settings.hints = false
	await frames(5)
	check(guide.current == null and guide.shows_control("SUPER"), "with Hints off there are no prompts and the whole row shows")
	Settings.hints = true
	Party.cleared_missions.append(level._mission_id())
	await frames(5)
	check(guide.current == null and guide.shows_control("SUPER"), "nor on a return visit")
	Party.start_over()
