extends Node
## Headless test of the end of the demo: the broadcast, the thank-you screen,
## and carrying on afterwards, with real saves and real scene changes.
## Run:  godot --headless --path . --fixed-fps 60 res://tests/demo_end_test.tscn

const DIR := "user://test_saves_demo"
const CENTRE := "res://scenes/levels/city_centre.tscn"

var failures: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	StoryScene.openings = false
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func until(cond: Callable, limit := 600) -> bool:
	for i in limit:
		if cond.call():
			return true
		await get_tree().physics_frame
	return false


func press(action: StringName) -> void:
	for down in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await frames(2)


## Go to a scene the way the game does, and wait for it.
func go(scene: String) -> Node:
	get_tree().change_scene_to_file(scene)
	return await arrive(scene)


func arrive(scene: String) -> Node:
	await until(func() -> bool:
		var now := get_tree().current_scene
		return now != null and now.scene_file_path == scene)
	await frames(10)
	return get_tree().current_scene


func ending() -> DemoEnd:
	var found := get_tree().current_scene.find_children("*", "DemoEnd", false, false)
	return found[0] if not found.is_empty() else null


func clean() -> void:
	if DirAccess.dir_exists_absolute(DIR):
		for file in DirAccess.get_files_at(DIR):
			DirAccess.remove_absolute(DIR.path_join(file))


func _run() -> void:
	print("Demo end test")
	Saves.dir = DIR
	clean()
	get_tree().current_scene = null  # so changing scene leaves this test alone
	Saves.new_game(1)
	Party.join(&"sakura")
	for m in MissionData.all():
		if m.id != &"city_centre":
			Party.clear_mission(m.scene)

	print("Closed in the middle of the broadcast")
	var level: CityCentreLevel = await go(CENTRE)
	Party.mark(CityCentreLevel.BROADCAST)
	Saves.save_now()
	check(Saves.load_game(1) == CENTRE, "Continue leads back to the City Centre")
	level = await go(CENTRE)
	check(ending() == null and level.broadcast().usable(), "where the footage can be sent again")

	print("The relay")
	level._on_relay_entered(level.hero)
	check(level.broadcast().playing and not level.mission_cleared, "nobody walks past the broadcast")
	level.broadcast()._skip = true
	check(await until(func() -> bool: return ending() != null, 1200), "the thank-you comes up after it")
	check(get_tree().paused, "with the game stopped behind it")
	check(Party.cleared_missions.has(&"city_centre"), "the mission is finished")
	check(Saves.state_of(Saves._read(1)) == Saves.Slot.OK and "city_centre" in Saves._read(1)["party"]["cleared_missions"], "and already saved")

	print("Back to the bunker")
	await press(&"ui_accept")
	check(ending() != null, "a button pressed too early does nothing")
	await until(func() -> bool: return ending().buttons[0].has_focus())
	await press(&"pause")
	check(not (level.get_node(^"UI/EquipMenu") as PauseMenu).is_open, "the pause menu stays shut")
	await press(&"ui_accept")
	var hub := await arrive(Saves.HUB_SCENE)
	check(hub.scene_file_path == Saves.HUB_SCENE and not get_tree().paused, "the first choice is the bunker, and the game runs again")

	print("Carrying on")
	check(MissionData.all().all(func(m: MissionData) -> bool: return Party.ward_open(m.id)), "every ward in the demo can be visited")
	Saves.visit(CENTRE)
	level = await go(CENTRE)
	await frames(60)
	check(ending() == null and not level.broadcast().usable(), "the City Centre doesn't end the demo twice")
	check(level.can_leave() and not level.mission_cleared, "and can be explored and left")
	level._on_relay_entered(level.hero)
	check(level.clear_panel.visible and ending() == null, "its relay works like any other")
	Party.mark(&"found_after_the_demo")
	Saves.save_now()
	Party.reset()
	check(Saves.load_game(1) == Saves.HUB_SCENE, "Continue leads to the bunker")
	check(Party.has_mark(&"found_after_the_demo") and Party.cleared_missions.has(&"city_centre"), "with everything done since")

	print("Quitting from the thank-you")
	Party.cleared_missions.erase(&"city_centre")
	level = await go(CENTRE)
	level.finish_demo()
	await until(func() -> bool: return ending().buttons[0].has_focus())
	await press(&"ui_down")
	check(ending().buttons[1].has_focus(), "down moves to the second choice")
	await press(&"ui_accept")
	await arrive(PauseMenu.TITLE_SCENE)
	check(Saves.slot == 0 and Saves.load_game(1) == Saves.HUB_SCENE and Party.cleared_missions.has(&"city_centre"), "saves, and Continue leads to the bunker")

	print("When there is more story")
	Party.reset()
	Saves.slot = 0
	level = await go(CENTRE)
	level.demo_end = null
	level.finish_demo()
	check(ending() == null and not level.mission_cleared, "with no demo end set, the broadcast doesn't finish the ward")
	level._on_relay_entered(level.hero)
	check(level.mission_cleared and level.clear_panel.visible, "the relay does")

	clean()
	print("%d failure(s)" % failures.size())
	Sfx.stop_all()
	Music.stop(0.0)
	await frames(5)
	get_tree().quit(1 if failures.size() else 0)
