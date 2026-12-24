extends Node
## Headless test for Ward-7 (Chapter 2): the 3D set and colliders match
## layout.json, every jump on the way to the relay can be made with real inputs
## (including the moving platforms), secrets can be reached, the lasers and
## searchlights work, and reaching the relay clears the mission.
## Run:  godot --headless --path . res://tests/ward7_test.tscn

var failures: Array[String] = []
var level: Ward7Level
var hero: HeroController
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


func place(at: Vector2) -> void:
	hero.global_position = at
	hero.velocity = Vector2.ZERO
	await frames(6)
	for i in 120:
		if hero.state == HeroController.State.MOVE:
			return
		await get_tree().physics_frame


## Stand on start, jump holding dir, and check the hero lands at height land_y.
func jump_to(start: Vector2, dir: float, land_y: float, what: String) -> void:
	await place(start)
	input.axis = dir
	input.press(&"jump")
	var landed := false
	for i in 120:
		await get_tree().physics_frame
		if i > 6 and hero.is_on_floor():
			landed = true
			break
	input.axis = 0.0
	input.release(&"jump")
	await frames(2)
	var y := hero.global_position.y
	check(landed and absf(y - land_y) < 3.0, "%s (landed at %.0f, %.0f)" % [what, hero.global_position.x, y])


func platform(id: String) -> MovingPlatform:
	return level.get_node("Stage/Platforms/" + id)


## Hold a moving platform at the start (0) or far end (1) of its run.
func hold(id: String, end: int) -> void:
	var p := platform(id)
	p.set_cycle_time(0.0 if end == 0 else p.wait_time + p.travel_time)
	await frames(2)


func _same_layout(a: Dictionary, b: Dictionary) -> bool:
	a = a.duplicate()
	b = b.duplicate()
	a.erase("comment")
	b.erase("comment")
	return JSON.stringify(a) == JSON.stringify(b)


func _run() -> void:
	Party.reset()
	# These would hold the hero still in the middle of the test.
	Party.mark(&"ward7_relay_talk")
	level = load("res://scenes/levels/ward7.tscn").instantiate()
	add_child(level)
	hero = level.hero
	hero.input = input
	await frames(10)
	print("Ward-7 test")

	var on_disk = JSON.parse_string(FileAccess.get_file_as_string(level.layout_path))
	var from_scene = JSON.parse_string(JSON.stringify(level.layout))
	check(on_disk is Dictionary and _same_layout(on_disk, from_scene),
		"layout.json matches the scene (if not: open and save the scene, or run tools/godot/write_stage_layout.tscn)")
	check(level.find_children("*", "MeshInstance3D", true, false).size() >= 200, "loads the 3D set")
	check(level.find_children("*", "OmniLight3D", true, false).size() >= 80, "turns set markers into lights")
	check(level.boss is RelayCaptainFight, "the stage finds its own boss")
	check(hero.is_on_floor() and absf(hero.global_position.y) < 1.0, "hero starts on the first roof")
	check(level.items_total == 4, "4 pieces of gear counted (%d)" % level.items_total)
	check(level.lore_total == 15, "15 lore entries placed (%d)" % level.lore_total)
	for node in level.get_node("Stage/Lore").get_children():
		check(Party.lore_items.has(node.lore_id), "lore entry '%s' exists" % node.lore_id)
	for node in level.get_node("Items").get_children():
		check(Party.get_item(node.item_id) != null or Party.consumables.has(node.item_id), "item '%s' exists" % node.item_id)
	for p in level.get_node("Stage/Platforms").get_children():
		check(p._model != null, "%s shows its 3D model" % p.name)

	# Each searchlight can see the roof, and standing in the beam raises the alarm.
	level.get_node("Enemies").free()
	level.boss.mark_beaten()
	var light: SearchLight = level.get_node("Stage/SearchLights/SearchLight1")
	light._clock = 0.0
	await place(Vector2(light.global_position.x, -40))
	check(light._alarm > 0.0 or light.sees(hero.global_position + Vector2(0, -30)), "standing under the searchlight is seen")
	for i in 60:
		light._clock = 0.0
		await get_tree().physics_frame
	check(light._calls == 1 and light._spawned.size() == 1, "the alarm calls in one Red Circuit blade")
	for e in light._spawned:
		e.queue_free()
	level.get_node("Stage/SearchLights").queue_free()

	# Lasers hurt while they're on and let you through while they're off.
	var lasers: LaserGrid = level.get_node("Stage/Hazards/Lasers1")
	lasers.set_cycle_time(lasers.idle_time + lasers.warn_time + 0.1)
	hero._invulnerable = 0.0
	var hp := hero.hp
	await place(Vector2(lasers.global_position.x + 12.0, 200))
	check(hero.hp < hp, "live lasers hurt")
	check((level.get_node("Stage/Hazards/PenLasers") as LaserGrid).is_active(), "the sealed pen's lasers never switch off")
	level.get_node("Stage/Hazards").queue_free()
	Party.restore_hp()

	# 1. Tenement rooftops.
	await jump_to(Vector2(290, 0), 1.0, -40, "Rooftops: roof onto the vent housing")
	await jump_to(Vector2(440, -40), 1.0, -88, "Rooftops: vent housing to catwalk 1")
	await jump_to(Vector2(630, -88), 1.0, -140, "Rooftops: catwalk 1 to catwalk 2")
	await jump_to(Vector2(915, 0), 1.0, -28, "Rooftops: gap to the second roof")
	await jump_to(Vector2(1315, -28), 1.0, -78, "Rooftops: roof onto the hut's vent")
	await jump_to(Vector2(1432, -78), 1.0, -128, "Rooftops: vent onto the hut")
	var gate := level.get_node("Stage/Gates/HutGate") as FlameGate
	await place(Vector2(1470, -28))
	hero.facing = 1
	input.tap(&"dash")
	await frames(30)
	check(gate.broken and hero.global_position.x > 1520.0, "Rooftops: Flame Dash opens the hut (Ashweave Cloak)")
	await jump_to(Vector2(1885, -28), 1.0, -14, "Rooftops: roof to the plank")
	await jump_to(Vector2(1998, -14), 1.0, 0, "Rooftops: plank to the third roof")

	# 2. Crane crossing.
	await hold("Hoist1", 0)
	await jump_to(Vector2(2990, 0), 1.0, 0, "Cranes: roof onto hoist 1")
	var ride_x := hero.global_position.x
	await frames(200)
	check(hero.global_position.x > ride_x + 200.0 and absf(hero.global_position.y) < 3.0, "Cranes: hoist 1 carries the hero across")
	check(level.last_safe_floor.x < 3010.0, "Cranes: a moving hoist is never the rescue spot")
	await hold("Hoist1", 1)
	await jump_to(Vector2(3470, 0), 1.0, -30, "Cranes: hoist 1 to the first container")
	await hold("Hoist2", 0)
	await jump_to(Vector2(3790, -30), 1.0, -20, "Cranes: container to hoist 2")
	await frames(170)
	check(hero.global_position.y < -160.0, "Cranes: hoist 2 lifts the hero")
	await hold("Hoist2", 1)
	await jump_to(Vector2(3960, -170), 1.0, -170, "Cranes: hoist 2 to girder 1")
	await jump_to(Vector2(4196, -170), 1.0, -170, "Cranes: girder 1 to girder 2")
	await place(Vector2(4243, -150))
	await frames(50)
	check(absf(hero.global_position.y - 60.0) < 3.0, "Cranes: dropping between the girders lands on the hidden container (Redline Edge)")
	await hold("HoistReturn", 0)
	await jump_to(Vector2(4330, 60), 1.0, 50, "Cranes: hidden container to the return hoist")
	await hold("HoistReturn", 1)
	await jump_to(Vector2(4420, -110), 0.0, -170, "Cranes: return hoist back up to girder 2")
	await hold("Hoist3", 0)
	await jump_to(Vector2(4470, -170), 1.0, -130, "Cranes: girder 2 to hoist 3")
	await hold("Hoist3", 1)
	await jump_to(Vector2(4870, -130), 1.0, -80, "Cranes: hoist 3 to the last container")
	await jump_to(Vector2(5130, -80), 1.0, -40, "Cranes: container to the slaughterhouse")

	# A fall costs a little health and puts the hero back on solid ground.
	await place(Vector2(5300, -40))
	Party.restore_hp()
	hero.hp = Party.get_hp(hero.hero.id)
	hp = hero.hp
	hero.global_position = Vector2(4900, 180)
	await frames(40)
	check(hero.hp < hp and hero.hp > 0 and hero.global_position.x > 5200.0, "Cranes: falling returns the hero to the last solid roof")

	# 3. Slaughterhouse roof and killing floor.
	await jump_to(Vector2(5510, -40), 1.0, -80, "Slaughterhouse: roof onto the vent")
	await jump_to(Vector2(5670, -80), 1.0, -130, "Slaughterhouse: vent to catwalk 1")
	await jump_to(Vector2(5905, -130), 1.0, -182, "Slaughterhouse: catwalk 1 to catwalk 2 (Watcher's Lens)")
	await place(Vector2(6570, -40))
	input.axis = 1.0
	await frames(170)
	input.axis = 0.0
	check(absf(hero.global_position.y - 200.0) < 3.0, "Killing floor: walk down the steps")
	await jump_to(Vector2(7200, 200), 1.0, 146, "Killing floor: onto catwalk 1")
	await jump_to(Vector2(7330, 146), 1.0, 94, "Killing floor: catwalk 1 to 2")
	await jump_to(Vector2(7530, 94), 1.0, 40, "Killing floor: catwalk 2 to 3")
	await hold("MeatRail1", 0)
	await jump_to(Vector2(7550, 200), 1.0, 190, "Killing floor: floor onto the meat rail")
	await hold("MeatRail1", 1)
	await jump_to(Vector2(7820, 190), 1.0, 200, "Killing floor: meat rail to the far side")

	# 4. Relay tower.
	await jump_to(Vector2(8940, 200), 1.0, 146, "Tower: floor to tier 1")
	await jump_to(Vector2(8970, 146), -1.0, 92, "Tower: tier 1 to 2")
	await jump_to(Vector2(8800, 92), -1.0, 38, "Tower: tier 2 to 3")
	await jump_to(Vector2(8750, 38), 1.0, -16, "Tower: tier 3 to 4")
	await jump_to(Vector2(8940, -16), 1.0, -70, "Tower: tier 4 to 5")
	await hold("TowerHoist", 0)
	await jump_to(Vector2(9000, -70), -1.0, -80, "Tower: tier 5 to the hoist")
	await hold("TowerHoist", 1)
	await jump_to(Vector2(8880, -295), -1.0, -300, "Tower: hoist to tier 6")
	await jump_to(Vector2(8840, -300), 1.0, -352, "Tower: tier 6 to 7")
	await jump_to(Vector2(8900, -352), -1.0, -404, "Tower: tier 7 to 8")
	await jump_to(Vector2(8840, -404), 1.0, -458, "Tower: tier 8 to 9")
	await jump_to(Vector2(8990, -458), 1.0, -512, "Tower: tier 9 to 10")
	await jump_to(Vector2(9035, -512), -1.0, -566, "Tower: tier 10 to 11")
	await jump_to(Vector2(9030, -566), 1.0, -620, "Tower: tier 11 onto the crown")

	# 5. The relay ends the stage.
	check(not level.mission_cleared, "mission not cleared before the relay")
	await place(Vector2(10560, -620))
	input.axis = 1.0
	await frames(60)
	input.axis = 0.0
	await frames(5)
	check(level.mission_cleared and level.clear_panel.visible, "reaching the relay clears the mission")
	check("RELAY DARK" in level.clear_label.text and "Lore found  0 / 15" in level.clear_label.text, "the clear panel counts this stage")

	check(level.get_children().any(func(n: Node) -> bool: return n is SafehouseTravel), "a cleared Ward-7 offers the way back to the safehouse")

	print("%d failure(s)" % failures.size())
	Sfx.stop_all()
	await frames(5)
	get_tree().quit(1 if failures.size() > 0 else 0)
