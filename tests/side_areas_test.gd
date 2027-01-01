extends Node
## Headless test for Cinder Ward's side areas: every alley leads in and out,
## the climbs can be made, Renji's memory plays and gives control back, each
## side quest can be finished for its reward, and every collectable is placed.
## Run:  godot --headless --path . res://tests/side_areas_test.tscn

const LAYOUT := "res://levels/cinder_side/layout.json"

var failures: Array[String] = []
var level: CinderWardLevel
var side: SideDistrict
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


func can_move() -> void:
	for i in 120:
		if hero.state == HeroController.State.MOVE and hero.is_on_floor():
			return
		await get_tree().physics_frame


func block(name: String) -> SolidBlock:
	return side.get_node("Level/" + name)


## Jump off one block and land on the next one up.
func hop(from: String, to: String, x: float, dir: float) -> void:
	var a := block(from)
	var b := block(to)
	hero.global_position = Vector2(x, a.global_position.y)
	hero.velocity = Vector2.ZERO
	await frames(4)
	await can_move()
	input.axis = dir
	input.press(&"jump")
	var landed := false
	for i in 150:
		await get_tree().physics_frame
		if i > 6 and hero.is_on_floor():
			landed = absf(hero.global_position.y - b.global_position.y) < 2.0
			break
	input.axis = 0.0
	input.release(&"jump")
	await frames(2)
	check(landed, "climb: %s to %s (at %.0f, %.0f)" % [from, to, hero.global_position.x, hero.global_position.y])


func door(from_side: bool, name: String) -> BuildingDoor:
	return (side if from_side else level).get_node("Stage/Doors/" + name)


func giver(path: String) -> QuestGiver:
	return get_tree().get_nodes_in_group(&"quest_giver").filter(func(g: Node) -> bool: return g.name == path)[0]


## Walk onto a pickup by putting the hero on it.
func take(id: StringName) -> void:
	for node in level.find_children("*", "Area2D", true, false):
		var k := node as KeepsakePickup
		if k and k.collectable_id == id:
			hero.global_position = k.global_position
			hero.velocity = Vector2.ZERO
			await frames(4)
			return


func _run() -> void:
	Party.reset()
	level = load("res://scenes/levels/cinder_ward.tscn").instantiate()
	add_child(level)
	await frames(3)
	hero = level.hero
	hero.input = input
	side = level.get_node("SideDistrict")
	var arena: AmbushArena = side.get_node("Stage/Ambushes/MarketAmbush")
	var market: SideArea = side.get_node("Stage/Areas/MarketRow")
	var strangers := arena._enemies.filter(func(e: Enemy) -> bool: return level.area_at(e.global_position) != market)
	check(arena._enemies.size() > 0 and strangers.is_empty(), "Market Row's fight only waits for its own enemies (%d, %d from elsewhere)" % [arena._enemies.size(), strangers.size()])
	for street: AmbushArena in level.get_node("Stage/Ambushes").get_children():
		check(street._enemies.size() > 0 and street._enemies.all(func(e: Enemy) -> bool: return level.area_at(e.global_position) == null), "%s only waits for street enemies" % street.name)
	for enemy in get_tree().get_nodes_in_group(&"cinder_enemy"):
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
		(enemy as Node2D).position.y -= 5000.0  # out of the way of the climbs

	# The layout the 3D set was built from.
	var made = JSON.parse_string(JSON.stringify(StageLayout.collect(side, side.px_per_metre)))
	var saved = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	made.erase("comment")
	saved.erase("comment")
	check(JSON.stringify(made, "", true) == JSON.stringify(saved, "", true), "the side areas' layout.json matches the scene (if not: open and save cinder_side.tscn)")
	check(level.enemies_total == 43, "optional fights aren't in the mission's enemy count (%d)" % level.enemies_total)

	# Doors: in, name and 3D set, and out again.
	check(not side.get_node("Set3D").visible and level.get_node("Set3D/Ward").visible, "the side areas aren't drawn from the street")
	check(not door(false, "DojoBackAlley").travel(hero) and level.side_area == null,
		"the dojo's back lane is bolted from the street")
	for pair: Array in [["LanternRowAlley", "RowIn", "LanternRow"], ["LaundryAlley", "CourtIn", "LaundryCourt"],
			["SidingHatch", "SidingIn", "Siding"], ["MarketRowAlley", "MarketIn", "MarketRow"], ["MarketEastAlley", "MarketOut", "MarketRow"]]:
		door(false, pair[0]).travel(hero)
		await frames(3)
		var inside: bool = level.side_area != null and level.side_area.name == pair[2]
		var drawn: bool = side.get_node("Set3D").visible and not level.get_node("Set3D/Ward").visible
		var fits: bool = level.camera.limit_top == int(level.side_area.global_position.y) if inside else false
		await can_move()
		check(inside and drawn and fits and hero.is_on_floor(), "%s leads into %s" % [pair[0], pair[2]])
		door(true, pair[1]).travel(hero)
		await frames(3)
		check(level.side_area == null and not side.get_node("Set3D").visible and level.camera.limit_right > 20000, "%s leads back out" % pair[1])
	door(false, "LanternRowAlley").travel(hero)
	door(true, "RowDojoGate").travel(hero)
	await frames(2)
	check(level.side_area and level.side_area.name == "OldDojo", "Lantern Row's gate opens on the old dojo")
	door(true, "DojoBackLane").travel(hero)
	await frames(2)
	check(level.side_area == null and absf(hero.global_position.x - 2256.0) < 4.0, "the back lane comes out on Noodle Street")
	check(door(false, "DojoBackAlley").travel(hero) and level.side_area.name == "OldDojo", "and stays unbolted after that")

	# Falling in a side area: back at the door or the last checkpoint in there.
	hero.global_position = Vector2(2560, 2400)
	await frames(5)
	hero.global_position = Vector2(3000, 2400)
	level._on_hero_died()
	await get_tree().create_timer(1.7).timeout
	check(level.side_area != null and hero.global_position.distance_to(Vector2(2560, 2400)) < 30.0, "a fallen hero comes back inside the area")

	# Collectables: each is in the world exactly once and can be picked up.
	var board := giver("BoardGiver")
	board.use()
	board.use()
	check(Party.quests_active.has(&"name_board"), "the name board waits for its tags")
	var base := Party.max_hp_of(&"renji")
	var placed := {}
	for node in side.find_children("*", "Area2D", true, false) + level.get_node("Finds").get_children():
		if node is KeepsakePickup:
			placed[node.collectable_id] = placed.get(node.collectable_id, 0) + 1
	for id: StringName in Party.collectables:
		if placed.has(id):
			await take(id)
			check(placed.get(id, 0) == 1 and Party.has_mark(id), "%s can be found" % Party.collectables[id].title)
	check(placed.size() == 12 and Party.collectable_count(&"cinder_ward") == Vector2i(10, 20), "10 of the ward's 20 collectables are down these alleys")
	check(Party.max_hp_of(&"renji") == base + 3 * Party.CORE_HP, "three Ember Cores raise max HP")

	# The climbs. The memory is marked as seen, or the way across the hall would start it.
	Party.mark(&"memory_dojo")
	await can_move()
	for h: Array in [["RowGround", "RowCrate1", 346.0, 1.0], ["RowCrate1", "RowAwning1", 408.0, 1.0], ["RowAwning1", "RowAc", 548.0, 1.0], ["RowAc", "RowBalcony1", 655.0, 1.0],
			["RowBalcony1", "RowBalcony2", 948.0, 1.0], ["RowGround", "RowCrate2", 1162.0, 1.0], ["RowCrate2", "RowAwning2", 1224.0, 1.0],
			["DojoFloor", "DojoRubble", 3025.0, 1.0], ["DojoRubble", "DojoBeam3", 3075.0, -1.0], ["DojoBeam3", "DojoBeam2", 2955.0, -1.0], ["DojoBeam2", "DojoBeam1", 2755.0, -1.0],
			["CourtGround", "CourtDumpster", 220.0, 1.0], ["CourtDumpster", "CourtLanding1", 305.0, 1.0], ["CourtLanding1", "CourtLanding2", 535.0, 1.0],
			["CourtLanding2", "CourtLanding3", 755.0, 1.0], ["CourtLanding3", "CourtLanding4", 815.0, -1.0], ["CourtLanding4", "CourtLanding5", 522.0, -1.0],
			["CourtLanding5", "CourtLanding6", 215.0, -1.0], ["CourtLanding6", "CourtLanding7", 148.0, 1.0], ["CourtLanding7", "CourtLanding8", 405.0, 1.0], ["CourtLanding8", "CourtLanding9", 688.0, 1.0],
			["MarketGround", "MarketCrate", 470.0, 1.0], ["MarketCrate", "MarketAwning1", 538.0, 1.0], ["MarketAwning1", "MarketRoof1", 695.0, 1.0],
			["MarketRoof1", "MarketRoof2", 965.0, 1.0], ["MarketRoof2", "MarketRoof3", 1196.0, 1.0],
			["SidingGround", "SidingCrate1", 316.0, 1.0], ["SidingCrate1", "SidingCrate3", 372.0, 1.0], ["SidingCrate3", "SidingTrainRoof", 430.0, 1.0]]:
		await hop(h[0], h[1], h[2], h[3])

	# Renji's memory: plays by itself, holds the hero still, and hands everything back.
	level._enter_area(level.area_at(Vector2(2700, 2300)), Vector2(2700, 2400))
	level._inside_building = true
	var memory: DojoMemory = side.get_node("Quests/Memory")
	Party.keepsakes.erase(&"memory_dojo")
	hero.global_position = Vector2(2850, 2400)
	await frames(8)
	check(memory.playing and hero.input != input, "walking into the hall starts the memory")
	memory._skip = true
	await memory.finished
	check(hero.input == input and level.camera.target == hero and level.get_node("UI/HUD").visible and level.rain.visible
		and level.get_node("UI/EquipMenu").process_mode == Node.PROCESS_MODE_ALWAYS, "skipping it gives control, camera and menu back")
	hero.global_position = Vector2(2600, 2400)
	await frames(4)
	hero.global_position = Vector2(2850, 2400)
	await frames(8)
	check(not memory.playing, "it doesn't start by itself twice")

	# Quests.
	for n in 4:
		(side.get_node("Quests/Lantern%d" % (n + 1)) as QuestLamp).use()
	var hana := giver("Hana")
	hana.use()
	check(Party.quests_active.has(&"leave_one_lit"), "Hana gives her quest")
	hana.use()
	check(not Party.quests_done.has(&"leave_one_lit") and not side.get_node("Quests/HanaMori").awake, "Hana can't wake while the relay is up")
	check(Party.only_relay_left(&"leave_one_lit"), "...and the relay is all that's left")
	Party.cleared_missions.append(&"cinder_ward")
	hana.use()
	check(Party.quests_done.has(&"leave_one_lit") and Party.owned.has(&"paper_lantern") and side.get_node("Quests/HanaMori").awake,
		"four lanterns wake Hana, and she gives the Paper Lantern")
	board.use()
	check(Party.quests_done.has(&"name_board") and Party.owned.has(&"cedar_tag"), "six tags fill the board")
	var okabe := giver("MrOkabe")
	okabe.use()
	okabe.use()
	check(Party.quests_done.has(&"two_bowls") and Party.owned.has(&"lucky_egg") and level.get_node("Hollows/NoodleHollow2").awake, "Mr. Okabe remembers Emi")
	var imai := giver("MissImai")
	Party.keepsakes.erase(&"market_wall")
	imai.use()
	imai.use()
	check(not Party.quests_done.has(&"count_to_nine"), "Miss Imai's quest needs the drawings too")
	hero.global_position = Vector2(1700, 5600)
	await frames(6)
	imai.use()
	check(Party.quests_done.has(&"count_to_nine"), "Miss Imai stops counting")
	check(Party.quest_count(&"cinder_ward") == Vector2i(4, 9), "4 of the ward's 9 side quests are down here, all done")

	# The page in the pause menu, and starting over.
	var menu := level.get_node("UI/EquipMenu")
	menu.open()
	menu.show_page(menu.quest_log)
	check(menu.quest_log.visible and menu.quest_log.rows().size() == 7, "the side quest page lists 4 quests and 3 sets")
	await get_tree().process_frame
	await get_tree().process_frame
	check(not menu.gear.visible, "and hides the gear page")
	menu.close()
	await get_tree().process_frame
	await frames(3)
	Party.start_over()
	check(Party.keepsakes.is_empty() and Party.quests_done.is_empty() and Party.quests_active.is_empty(), "a new game forgets it all")

	print("%d failure(s)" % failures.size())
	Sfx.stop_all()
	await frames(4)
	get_tree().quit(1 if failures else 0)

