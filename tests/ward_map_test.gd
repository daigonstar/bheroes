extends Node
## Headless test of the ward map (Select / M) and the minimap: every ward's
## places have their own spot, it only shows what's been on screen, the save
## keeps it, and the buttons do what they should.
## Run:  godot --headless --path . --fixed-fps 60 res://tests/ward_map_test.tscn

const DIR := "user://test_map_saves"

var failures: Array[String] = []


func _ready() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func press(action: StringName) -> void:
	for down in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await frames(2)


func pad(button: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		await frames(2)


func open_stage(scene: String) -> CinderWardLevel:
	var level: CinderWardLevel = load(scene).instantiate()
	add_child(level)
	await frames(4)
	return level


func close_stage(level: CinderWardLevel) -> void:
	level.free()
	await frames(2)


func check_ward(mission: MissionData) -> void:
	print(mission.title)
	Party.start_over()
	var level := await open_stage(mission.scene)
	var atlas := level.atlas
	check(atlas.places.size() == get_tree().get_nodes_in_group(&"side_area").filter(func(a: SideArea) -> bool: return a.on_map).size() + 1 + rooms(level), "every side area and room is on it (%d places)" % atlas.places.size())
	check(atlas.places.all(func(p: WardPlace) -> bool: return p == atlas.main or p.title != ""), "and each has a name")
	var clash := ""
	for a in atlas.places:
		for b in atlas.places:
			if a != b and a != atlas.main and b != atlas.main and Rect2(a.at, a.rect.size).intersects(Rect2(b.at, b.rect.size)):
				clash = "%s and %s" % [a.title, b.title]
	check(clash == "", "none are drawn over each other" + clash)
	check(atlas.places.all(func(p: WardPlace) -> bool: return p == atlas.main or not (p.solids + p.ledges).is_empty()), "each has its floors")
	check(atlas.found() == 1 and atlas.here == atlas.main, "only the start is on it at first")
	check(atlas.main.seen.size() <= 20, "and only what was on screen (%d cells)" % atlas.main.seen.size())
	# Through the first door off the main route, there and back.
	for door: BuildingDoor in get_tree().get_nodes_in_group(&"cinder_door"):
		var to := atlas.place_at(door.target_door().global_position)
		if door.bolted() or door.locked() or level.area_at(door.global_position) or to == atlas.main:
			continue
		level.hero.global_position = door.global_position
		level.camera.snap_to_target()
		for i in 6:
			await get_tree().physics_frame
		check(atlas.marks().any(func(m: Dictionary) -> bool: return m.kind == WardAtlas.Mark.DOOR_NEW), "a door they haven't been through stands out")
		door.travel(level.hero)
		await frames(3)
		check(atlas.here == to and to.visited(), "going through puts %s on the map" % to.title)
		check(not atlas.marks().any(func(m: Dictionary) -> bool: return m.kind == WardAtlas.Mark.DOOR_NEW and m.place == atlas.main), "and the door stops standing out")
		check(atlas.links().size() >= 1, "with a line between them")
		break
	# Kept when they leave, in the save's own format.
	var before := {}
	for p in atlas.places:
		before[p.key] = p.seen.keys()
	var known := atlas._known.size()
	await close_stage(level)
	var file: Variant = JSON.parse_string(JSON.stringify(Party.save_state()))
	Party.start_over()
	check(Party.explored.is_empty(), "a new game starts with an empty map")
	Party.load_state(file)
	level = await open_stage(mission.scene)
	atlas = level.atlas
	var same := atlas.places.all(func(p: WardPlace) -> bool:
		return before[p.key].all(func(c: Vector2i) -> bool: return p.seen.has(c)))
	check(same and atlas.found() == 2 and atlas._known.size() >= known, "a save brings it all back")
	await close_stage(level)


## Rooms inside the main route's buildings: each has its own camera box.
func rooms(level: CinderWardLevel) -> int:
	var boxes := {}
	for door: BuildingDoor in get_tree().get_nodes_in_group(&"cinder_door"):
		if door.interior_bounds.has_area():
			boxes[door.interior_bounds] = true
	return boxes.size()


func check_cells() -> void:
	print("Remembering cells")
	var a := WardPlace.new()
	a.rect = Rect2(-400, -900, 3000, 1200)
	a.look(Rect2(-400, -900, 640, 360))
	a.look(Rect2(1500, -100, 640, 360))
	var b := WardPlace.new()
	b.rect = a.rect
	b.unpack(a.pack())
	check(a.seen.size() > 10 and b.seen.size() == a.seen.size() and a.seen.keys().all(func(c: Vector2i) -> bool: return b.seen.has(c)), "come back the same, left of and above zero too")
	var small := WardPlace.new()
	small.rect = Rect2(-400, -900, 700, 1200)
	small.unpack(a.pack())
	check(small.seen.size() < a.seen.size() and small.visited(), "a place that got smaller drops what's gone")
	for bad in ["", ":", "nonsense"]:
		small.unpack(bad)
	small.unpack("0,0,-4,2:AAAA")
	check(small.visited(), "a damaged entry is skipped")


func check_buttons() -> void:
	print("The buttons")
	Party.start_over()
	var level := await open_stage("res://scenes/levels/cinder_ward.tscn")
	var map := get_tree().get_first_node_in_group(WardMap.GROUP) as WardMap
	var menu := level.get_node("UI/EquipMenu")
	var minimap := level.get_node("UI/HUD").find_children("*", "Minimap", true, false)
	await pad(JOY_BUTTON_BACK)
	check(map.is_open and get_tree().paused, "Select opens the map and pauses")
	var was := map.zoom
	await press(&"ui_accept")
	check(map.zoom != was, "A zooms")
	map.pan(Vector2(99999, 99999))
	check(map.looking_at.x <= map._edges.end.x and map.looking_at.y <= map._edges.end.y, "it can't be scrolled out of sight")
	await press(&"pause")
	await frames(3)
	check(not map.is_open and not menu.is_open and not get_tree().paused, "Start closes it without opening the pause menu")
	await press(&"map")
	check(map.is_open, "M opens it too")
	Settings.minimap = true
	map._process(0.0)
	await press(&"map")
	await frames(3)
	check(not map.is_open and not get_tree().paused, "and closes it")
	check(minimap.size() == 1 and minimap[0].visible, "the minimap shows")
	Settings.minimap = false
	await frames(2)
	check(not minimap[0].visible, "and can be turned off")
	Settings.minimap = true
	await press(&"pause")
	check(menu.is_open, "the pause menu still opens afterwards")
	await press(&"map")
	check(not map.is_open, "and the map stays shut while it's open")
	menu.close()
	await frames(4)
	check(not InputMap.action_get_events(&"reset_room").any(func(e: InputEvent) -> bool: return e is InputEventJoypadButton), "Select no longer runs the stage again")
	await close_stage(level)


func check_cutscene() -> void:
	print("During a cutscene")
	Party.start_over()
	StoryScene.openings = true
	var level := await open_stage("res://scenes/levels/cinder_ward.tscn")
	StoryScene.openings = false
	await frames(30)
	var map := get_tree().get_first_node_in_group(WardMap.GROUP) as WardMap
	check(StoryScene.showing, "a new game opens on a scene")
	var cells := level.atlas.main.seen.size()  # what was on screen before it began
	await frames(120)
	await press(&"map")
	check(not map.is_open and not get_tree().paused, "Select doesn't open the map over it")
	check(level.atlas.main.seen.size() == cells, "and what its camera shows isn't put on the map")
	await press(&"pause")  # the film
	await frames(60)
	await press(&"pause")  # Renji's part of the scene
	for i in 300:
		if not StoryScene.showing:
			break
		await frames(1)
	await frames(10)
	check(not StoryScene.showing and level.atlas.found() == 1, "the map starts once it's over")
	await press(&"map")
	check(map.is_open, "and Select opens it again")
	map.close()
	await frames(4)
	await close_stage(level)


func check_bunker() -> void:
	print("In the bunker")
	var hub: SafehouseHub = load(Saves.HUB_SCENE).instantiate()
	add_child(hub)
	await frames(4)
	await press(&"map")
	check(hub.world_map.is_open, "Select opens the city map")
	hub.world_map.close()
	await get_tree().create_timer(0.3).timeout
	check(not get_tree().paused, "and B closes it")
	hub.free()


func _run() -> void:
	Saves.dir = DIR
	Saves.slot = 0
	var shown := Settings.minimap
	StoryScene.openings = false
	check_cells()
	for mission in MissionData.all():
		await check_ward(mission)
	await check_buttons()
	await check_cutscene()
	await check_bunker()
	Settings.minimap = shown
	Sfx.stop_all()
	await frames(5)
	print("%d failure(s)" % failures.size())
	get_tree().quit(1 if failures.size() > 0 else 0)
