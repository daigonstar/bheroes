extends Node
## Headless sanity check that the whole game hangs together: every door and
## alley leads somewhere and back, every quest can be finished, everything in
## data/ can be found somewhere, and you can go from Cinder Ward to Ward-7 to
## the bunker and out again. Run it after adding a door, a quest or a stage:
##   godot --headless --path . res://tests/connections_test.tscn

const HUB := "res://scenes/hub/safehouse.tscn"
## Things in data/ for a later chapter: list their ids here until they're placed.
const NOT_PLACED_YET: Array[StringName] = []

## Side quests with steps in more than one ward.
const QUESTS_ACROSS_WARDS: Array[StringName] = [&"centre_all_wards"]

var failures: Array[String] = []
var lore_placed := {}
var items_placed := {}
var tracks := {}
var marks_anywhere := {}  # every mark something in the game can leave
var needs_elsewhere := {}  # a quest step that's done in another ward -> its quest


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


## Notes every id that nodes in a scene hand out, and the music they ask for.
func gather(root: Node, marks := {}) -> void:
	for node in root.find_children("*", "", true, false):
		if &"lore_id" in node and node.lore_id != &"":
			lore_placed[node.lore_id] = true
		for key: StringName in [&"item_id", &"drop_item", &"gift_item"]:
			if key in node and (node.get(key) is StringName or node.get(key) is String) and node.get(key) != &"":
				items_placed[StringName(node.get(key))] = true
		if &"music" in node and node.get(&"music") is StringName and node.music != &"":
			tracks[node.music] = true
		for key: StringName in [&"mark_id", &"talk_mark", &"collectable_id"]:
			if key in node and node.get(key) != &"":
				marks[node.get(key)] = marks.get(node.get(key), 0) + 1
		if node is StoryScene:  # "@mark id" in a cutscene
			for line: String in Array(node.lines).map(StoryCaption.bare):
				if line.begins_with("@mark "):
					marks[StringName(line.get_slice(" ", 1))] = marks.get(StringName(line.get_slice(" ", 1)), 0) + 1


func check_stage(mission: MissionData) -> void:
	print(mission.title)
	Party.reset()
	var level: CinderWardLevel = load(mission.scene).instantiate()
	add_child(level)
	await frames(3)
	var hero := level.hero
	for enemy in get_tree().get_nodes_in_group(&"cinder_enemy"):
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
		(enemy as Node2D).position.y -= 5000.0

	# Doors. Bolted and locked ones are opened first; side_areas_test covers the bolt.
	var areas := {}
	var doors := get_tree().get_nodes_in_group(&"cinder_door")
	for door: BuildingDoor in doors:
		if door.opens_from_other_side != &"":
			Party.mark(door.opens_from_other_side)
		Party.mark(door.locked_until)
	for door: BuildingDoor in doors:
		var name := String(level.get_path_to(door))
		if door.needs_hero != &"":  # a hero's own side mission
			Party.join(door.needs_hero)
			Party.set_pair([&"renji", door.needs_hero] as Array[StringName])
		var dest := door.target_door()
		if dest == null:
			check(false, "%s leads nowhere" % name)
			continue
		if dest.target_door() != door:
			check(false, "%s leads to %s, which doesn't lead back" % [name, dest.name])
		door.travel(hero)
		await frames(3)
		var landed := false
		for i in 60:
			await get_tree().physics_frame
			if hero.is_on_floor():
				landed = true
				break
		var area := level.area_at(dest.global_position)
		if area:
			areas[area] = true
		var close := hero.global_position.distance_to(dest.global_position) < 24.0
		if not (landed and close and level.side_area == area):
			check(false, "%s: standing at the other end (%s, at %s)" % [name, "landed" if landed else "fell", hero.global_position])
	check(true, "%d doors walked through" % doors.size())
	for district: SideDistrict in get_tree().get_nodes_in_group(&"side_district"):
		for area in district.parts(^"Stage/Areas"):
			if area.on_map:
				check(areas.has(area), "%s can be reached" % area.title)

	# Quests and collectables.
	var marks := {}
	gather(level, marks)
	marks_anywhere.merge(marks)
	for boss: AmbushBoss in level.find_children("*", "AmbushBoss", true, false):
		for quest: QuestData in Party.quests.values():
			if quest.board and quest.steps.any(func(s: QuestStep) -> bool: return s.needs.has(boss.mark_id) or s.needs.has((boss.get_parent() as AmbushArena).mark_id)):
				check(boss.body == null, "%s stays away until \"%s\" is taken" % [boss.title, quest.title])
	var givers := {}
	for giver: QuestGiver in get_tree().get_nodes_in_group(&"quest_giver"):
		givers[giver.quest_id] = giver
	for quest: QuestData in Party.quests.values():
		if quest.ward != mission.id:
			continue
		var missing: Array[StringName] = []
		var away := quest.id in QUESTS_ACROSS_WARDS
		for step in quest.steps:
			for need in step.needs:
				if need == mission.id:
					continue  # done once this ward's relay is taken
				if not marks.has(need) and away:
					needs_elsewhere[need] = quest.title
				elif not marks.has(need):
					missing.append(need)
		check(givers.has(quest.id) and missing.is_empty(), "\"%s\" can be started and finished %s" % [quest.title, missing if missing else ""])
		check(quest.reward_item == &"" or Party.get_item(quest.reward_item) != null, "...and its reward exists")
		if quest.reward_item != &"":
			items_placed[quest.reward_item] = true
	for thing: CollectableData in Party.collectables.values():
		if thing.ward == mission.id and marks.get(thing.id, 0) != 1:
			check(false, "%s is in the ward once (%d)" % [thing.title, marks.get(thing.id, 0)])
	level.queue_free()
	await frames(3)

	# Coming back later: what's been done stays done.
	for thing: CollectableData in Party.collectables.values():
		Party.mark(thing.id)
	for quest: QuestData in Party.quests.values():
		Party.start_quest(quest.id)
		for step in quest.steps:
			for need in step.needs:
				Party.mark(need)
		Party.finish_quest(quest.id)
	level = load(mission.scene).instantiate()
	add_child(level)
	await frames(3)
	var left := level.find_children("*", "Area2D", true, false).filter(func(n: Node) -> bool: return n is KeepsakePickup and not n.is_queued_for_deletion())
	check(left.is_empty(), "collectables stay collected on a second visit (%d came back)" % left.size())
	var asleep: Array[String] = []
	var mute: Array[String] = []
	for giver: QuestGiver in get_tree().get_nodes_in_group(&"quest_giver"):
		var hollow := giver.get_node_or_null(giver.hollow) if not giver.hollow.is_empty() else null
		if hollow and not hollow.awake:
			asleep.append(String(giver.name))
		elif hollow and hollow.label.text != giver.awake_line:
			mute.append(String(giver.name))
	check(asleep.is_empty() and mute.is_empty(), "people who woke up stay awake and say so %s" % [asleep + mute if asleep + mute else ""])
	level.queue_free()
	await frames(3)


func press(action: StringName) -> void:
	for down in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame


func wait_for_scene(path: String) -> bool:
	for i in 300:
		await get_tree().process_frame
		var now := get_tree().current_scene
		if now and now != self and now.scene_file_path == path and now.is_node_ready():
			return true
	return false


## The road between the stages, the way a player presses it: each stage leads on
## to its Next Stage, or back to the bunker if that one isn't in the game yet.
## A stage that nothing leads to yet is opened from the bunker's map.
func check_road() -> void:
	print("From stage to stage")
	Party.reset()
	var missions := MissionData.all()
	var titles := {}
	for m in missions:
		titles[m.scene] = m.title
	get_tree().change_scene_to_file(missions[0].scene)
	check(await wait_for_scene(missions[0].scene), "New Game's stage opens")
	Party.credits = 77
	for m in missions:
		if get_tree().current_scene.scene_file_path != m.scene:
			get_tree().change_scene_to_file(m.scene)
			check(await wait_for_scene(m.scene), "%s opens" % m.title)
		check(Party.credits == 77, "money and gear are still there in %s" % m.title)
		var level := get_tree().current_scene as CinderWardLevel
		var onward := level.next_stage if titles.has(level.next_stage) else HUB
		level._on_relay_entered(level.hero)
		if level is CityCentreLevel and level.demo_end:  # the relay plays the broadcast, which ends the demo
			level.broadcast()._skip = true
			await level.broadcast().finished
			await get_tree().create_timer(DemoEnd.DELAY + 0.3).timeout
			await press(&"ui_accept")
		else:
			await get_tree().create_timer(1.2).timeout
			await press(&"ui_accept")
		check(await wait_for_scene(onward), "clearing %s leads to %s" % [m.title, titles.get(onward, "the bunker")])
	if get_tree().current_scene.scene_file_path != HUB:
		get_tree().change_scene_to_file(HUB)
		await wait_for_scene(HUB)
	for m in missions:
		check(Party.cleared_missions.has(m.id), "the bunker knows %s is cleared" % m.title)
	for m in missions:
		await frames(5)
		get_tree().current_scene.travel(m.scene)
		check(await wait_for_scene(m.scene), "the city map leads to %s" % m.title)
		get_tree().change_scene_to_file(HUB)
		check(await wait_for_scene(HUB), "...and back")


func _run() -> void:
	# Stay loaded while the road swaps the current scene.
	get_tree().current_scene = null
	for mission in MissionData.all():
		check(ResourceLoader.exists(mission.scene), "%s has its scene" % mission.title)
		await check_stage(mission)
	var hub: Node = load(HUB).instantiate()
	gather(hub)
	hub.free()
	for file in ResourceLoader.list_directory("res://scenes/enemies"):
		var enemy: Node = load("res://scenes/enemies".path_join(file)).instantiate()
		if &"drop_item" in enemy and enemy.drop_item != &"":  # bosses are added by their fights
			items_placed[enemy.drop_item] = true
		enemy.free()
	print("Things to find")
	for need: StringName in needs_elsewhere:
		check(marks_anywhere.has(need), "%s, for \"%s\", is in one of the other wards" % [need, needs_elsewhere[need]])
	for id: StringName in Party.lore_items:
		if not lore_placed.has(id) and not NOT_PLACED_YET.has(id):
			check(false, "lore entry %s is somewhere in the game" % id)
	for id: StringName in lore_placed:
		if Party.get_lore(id) == null:
			check(false, "lore entry %s has its text" % id)
	for id: StringName in Party.items:
		var item: EquipmentData = Party.items[id]
		if item.shop_price > 0:  # Subaru sells it, once that mission is done
			check(item.shop_after == &"" or MissionData.find(item.shop_after) != null, "the shop gets %s after a real mission" % id)
			continue
		if not items_placed.has(id) and not Party.STARTING_ITEMS.has(id) and not Party.JOINING_ITEMS.values().has(id) and not NOT_PLACED_YET.has(id):
			check(false, "%s can be found somewhere" % id)
	for id: StringName in items_placed:
		if Party.get_item(id) == null and Party.get_consumable(id) == null and Party.get_material(id) == null:
			check(false, "item %s exists" % id)
	check(true, "%d lore entries and %d items checked" % [Party.lore_items.size(), Party.items.size()])
	var silent := tracks.keys().filter(func(t: StringName) -> bool:
		return not [".ogg", ".mp3", ".wav"].any(func(e: String) -> bool: return ResourceLoader.exists("res://assets/music/%s%s" % [t, e])))
	print("  note  music still to make: ", silent)
	await check_road()
	print("%d failure(s)" % failures.size())
	Music.stop() if Music.has_method(&"stop") else null
	Sfx.stop_all()
	await frames(4)
	get_tree().quit(1 if failures else 0)
