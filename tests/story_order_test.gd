extends Node
## Headless test that wards open in story order and stay open: on the city map,
## through the doors between wards, in old saves, and with the testing option.
## Run:  godot --headless --path . --fixed-fps 60 res://tests/story_order_test.tscn

const DIR := "user://test_order_saves"

var failures: Array[String] = []
var missions: Array[MissionData] = []


func _ready() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func open_wards() -> Array:
	return missions.map(func(m: MissionData) -> StringName: return m.id).filter(Party.ward_open)


func ids(from: int, to: int) -> Array:
	return missions.slice(from, to).map(func(m: MissionData) -> StringName: return m.id)


func wait_for_scene(path: String) -> Node:
	for i in 300:
		await get_tree().process_frame
		var now := get_tree().current_scene
		if now and now.scene_file_path == path and now.is_node_ready():
			for n in 8:
				await get_tree().physics_frame
			return now
	return null


func check_order() -> void:
	print("A new game")
	Party.start_over()
	for i in missions.size():
		check(open_wards() == ids(0, i + 1), "after %d chapters, %d wards are open" % [i, i + 1])
		Party.clear_mission(missions[i].scene)
	check(open_wards() == ids(0, missions.size()), "all of them are open to go back to at the end")
	check(not Party.ward_open(&"archon_spire"), "a ward that isn't in the game yet isn't open")


func check_new_chapter() -> void:
	print("An update that adds a chapter in the middle")
	Party.start_over()
	for m in missions.slice(0, 3):
		Party.clear_mission(m.scene)
	Party.cleared_missions.erase(missions[1].id)  # as if chapter 2 were new
	Party.opened_missions.erase(missions[1].id)
	check(Party.ward_open(missions[3].id), "a ward that was open stays open")
	check(Party.ward_open(missions[1].id), "and the new chapter is open too")


func check_old_saves() -> void:
	print("Saves from before wards opened in order")
	Party.start_over()
	var state := Party.save_state()
	state.erase("opened_missions")
	Party.load_state(state.duplicate(true))
	check(open_wards() == ids(0, 1), "one that had hardly started opens the first ward")
	state["cleared_missions"] = [String(missions[2].id)]
	Party.load_state(state.duplicate(true))
	check(open_wards() == ids(0, 4), "one that skipped ahead keeps what it reached, and all before it")
	var thing: CollectableData = Party.collectables.values().filter(func(c: CollectableData) -> bool: return c.ward == missions[3].id)[0]
	state["cleared_missions"] = []
	state["keepsakes"] = [String(thing.id)]
	Party.load_state(state.duplicate(true))
	check(open_wards() == ids(0, 4), "a collectable shows which ward they'd been to")
	Saves.dir = DIR
	Saves.new_game(1)
	state["keepsakes"] = []
	Saves._write(1, JSON.parse_string(JSON.stringify({"version": 1, "place": {"place": missions[4].id}, "party": state})))
	check(Saves.load_game(1) == missions[4].scene and open_wards() == ids(0, 5), "a save made inside a ward keeps that ward")
	Saves.slot = 0
	Saves.new_game(1)
	Party.clear_mission(missions[0].scene)
	Saves.save_now()
	Party.start_over()
	Saves.load_game(1)
	check(open_wards() == ids(0, 2), "what's open is saved")
	Saves.slot = 0
	for file in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(file))


func check_map() -> void:
	print("The city map")
	Party.start_over()
	get_tree().change_scene_to_file(Saves.HUB_SCENE)
	var hub := await wait_for_scene(Saves.HUB_SCENE) as SafehouseHub
	var map := hub.world_map
	Party.clear_mission(missions[0].scene)
	hub.open_map()
	var next := map.selected
	check(next.mission == missions[1].id and map.state_of(next) == WorldMap.State.OPEN, "it starts on the next chapter's ward")
	for w in map.wards:
		if w.mission == missions[2].id:
			map.selected = w
	check(map.state_of(map.selected) == WorldMap.State.DARK and map.name_of(map.selected) == "???", "a ward further on has no signal and no name")
	map.accept()
	check(map.is_open and not hub._busy and map._notice.contains(next.title), "it can't be picked, and says where to go first")
	Settings.all_wards_open = true
	check(map.state_of(map.selected) == WorldMap.State.OPEN, "the testing option opens it")
	Settings.all_wards_open = false
	map.selected = map.ward(WorldMap.HOME)
	check(map.state_of(map.selected) == WorldMap.State.OURS, "a finished ward is ours")
	map.accept()
	check(map.entry_open, "a finished ward asks where to start")
	map.confirm_entry()
	var level := await wait_for_scene(missions[0].scene) as CinderWardLevel
	check(level != null, "and can be gone back to")
	if level == null:
		return
	check(level.boss.phase == 3 and not level.mission_cleared, "its boss stays beaten")
	check(level.hero.is_on_floor() and level.hero.global_position.distance_to(level.spawn) < 60.0, "the hero starts where the ward does")
	print("The way home")
	var menu := level.get_node("UI/EquipMenu")
	menu.open()
	check(menu.system.rows().has(&"bunker"), "the pause menu of a finished ward has the bunker")
	menu.system.chosen.emit(&"bunker")
	check(await wait_for_scene(Saves.HUB_SCENE) != null and not get_tree().paused, "and it leads there")
	get_tree().current_scene.travel(missions[1].scene)
	level = await wait_for_scene(missions[1].scene) as CinderWardLevel
	check(level.boss.phase == 0, "a ward that isn't finished has its boss waiting")
	check(not level.get_node("UI/EquipMenu").system.rows().has(&"bunker"), "and no way out in the pause menu")


func _run() -> void:
	get_tree().current_scene = null
	missions = MissionData.all()
	Settings.all_wards_open = false
	Saves.slot = 0
	check_order()
	check_new_chapter()
	check_old_saves()
	await check_map()
	print("%d failure(s)" % failures.size())
	Sfx.stop_all()
	Music.stop(0.0)
	await get_tree().create_timer(0.2).timeout
	get_tree().quit(1 if failures else 0)
