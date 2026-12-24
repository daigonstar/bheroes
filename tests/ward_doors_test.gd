extends Node
## Headless test of the ways between wards (docs/dev/ward-connections.md):
## every WardDoor to a ward in the game leads to one that leads back, each opens
## when it should and not before, and going through puts the hero at the other
## end with the save knowing about it.
## Run:  godot --headless --path . res://tests/ward_doors_test.tscn

var failures: Array[String] = []


func _ready() -> void:
	StoryScene.openings = false
	Party.join(&"sakura")
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func wait_for_scene(path: String) -> CinderWardLevel:
	for i in 300:
		await get_tree().process_frame
		var now := get_tree().current_scene
		if now and now.scene_file_path == path and now.is_node_ready():
			for n in 8:
				await get_tree().physics_frame
			return now as CinderWardLevel
	return null


func open_ward(id: StringName) -> CinderWardLevel:
	var scene := ""
	for m in MissionData.all():
		if m.id == id:
			scene = m.scene
	get_tree().change_scene_to_file(scene)
	if get_tree().current_scene:
		await get_tree().process_frame
	return await wait_for_scene(scene)


func ward_doors(level: Node) -> Array:
	return get_tree().get_nodes_in_group(&"ward_door").filter(func(d: Node) -> bool: return level.is_ancestor_of(d))


func _run() -> void:
	get_tree().current_scene = null
	print("Ways between wards")
	Party.reset()
	Saves.slot = 0
	Settings.all_wards_open = false
	# Every way there is: ward -> path -> what it asks for.
	var ways := {}
	for mission in MissionData.all():
		var level := await open_ward(mission.id)
		var here := {}
		for door: WardDoor in ward_doors(level):
			here[String(level.get_path_to(door))] = {"ward": door.ward, "to": door.arrive_at, "built": door.built(), "needs": door.needs, "cleared": door.needs_cleared}
			check(not door.open(), "%s: %s is shut on a new game" % [mission.title, door.name])
			check(not door.shut_lines.is_empty(), "...and says why")
		ways[mission.id] = here
	var walked := 0
	for from: StringName in ways:
		for path: String in ways[from]:
			var way: Dictionary = ways[from][path]
			if not way["built"]:
				continue
			var back: Dictionary = ways.get(way["ward"], {}).get(way["to"], {})
			check(not back.is_empty(), "%s %s arrives at a door that's there (%s)" % [from, path, way["to"]])
			if back.is_empty():
				continue
			check(back["ward"] == from and back["to"] == path, "...and that one leads back")
			Party.reset()
			for id: StringName in way["needs"] + back["needs"]:
				Party.mark(id)
			for id: StringName in way["cleared"]:
				Party.cleared_missions.append(id)
			var level := await open_ward(from)
			var door: WardDoor = level.get_node(path)
			check(door.unlocked() and door.open() == Party.ward_open(way["ward"]) and not door.too_soon_lines.is_empty(), "%s: it doesn't lead ahead of the story" % door.name)
			for m in MissionData.all():
				if m.id != way["ward"]:
					Party.cleared_missions.append(m.id)
				else:
					break
			check(door.open(), "it opens once %s" % [way["needs"] + way["cleared"]])
			door.use()
			var there := await wait_for_scene(_scene(way["ward"]))
			check(there != null, "it leads to %s" % way["ward"])
			if there == null:
				continue
			var end := there.get_node(way["to"]) as WardDoor
			for i in 40:
				await get_tree().physics_frame
			check(there.hero.global_position.distance_to(end.global_position) < 24.0, "the hero stands at the other end (%s, wanted %s)" % [there.hero.global_position, end.global_position])
			check(there.hero.is_on_floor() and there.side_area == there.area_at(end.global_position), "...on the ground, in the right part of the ward")
			walked += 1
	check(walked >= 10, "%d ways walked" % walked)

	print("Going in by a door and then opening the ward the usual way")
	Party.reset()
	Saves.arrive(&"ward7", "Stage/Exits/RoofsToCinder")
	var other := await open_ward(&"cinder_ward")
	check(other.hero.global_position.x < 200.0, "an arrival meant for another ward is dropped")
	var usual := await open_ward(&"ward7")
	check(usual.hero.global_position.x < 100.0, "...and doesn't turn up later")

	print("%d failure(s)" % failures.size())
	Sfx.stop_all()
	Music.stop(0.0)
	await get_tree().create_timer(0.2).timeout
	get_tree().quit(1 if failures else 0)


func _scene(id: StringName) -> String:
	for m in MissionData.all():
		if m.id == id:
			return m.scene
	return ""
