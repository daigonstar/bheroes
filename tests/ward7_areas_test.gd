extends Node
## Headless test for the areas around Ward-7's rooftops (scenes/areas/ward7_*):
## every jump on their routes is made with real inputs, and everything placed in
## them (lore, art, doors) exists.
## Run:  godot --headless --path . res://tests/ward7_areas_test.tscn

const HERO := preload("res://scenes/heroes/hero.tscn")

## For each area: where to stand, which way to jump, and the height to land at.
## A jump on or off a moving platform adds its name and which end it waits at.
const ROUTES := {
	"ward7_tenement_row": [
		["street to fire escape 1", Vector2(730, 0), 1, -54],
		["fire escape 1 to 2", Vector2(895, -54), 1, -108],
		["fire escape 2 to 3", Vector2(965, -108), -1, -162],
		["fire escape 3 to 4", Vector2(895, -162), 1, -216],
		["fire escape 4 to the roof porch", Vector2(965, -216), -1, -256],
		["street to market crate", Vector2(1510, 0), 1, -40],
		["crate to stall 1", Vector2(1590, -40), 1, -84],
		["stall 1 to stall 2", Vector2(1770, -84), 1, -84],
		["stall 2 to stall 3", Vector2(2000, -84), 1, -100],
		["stall 3 to plank 1", Vector2(2250, -100), 1, -150],
		["plank 1 to plank 2", Vector2(2320, -150), -1, -204],
		["plank 2 to plank 3", Vector2(2130, -204), -1, -250],
		["plank 3 to plank 4", Vector2(1930, -250), -1, -296],
		["street to backroom crate", Vector2(2890, 0), 1, -54],
		["crate to backroom roof", Vector2(2990, -54), 1, -110],
		["street to landing 1", Vector2(3530, 0), 1, -50],
		["landing 1 to 2", Vector2(3770, -50), 1, -100],
		["landing 2 to 3", Vector2(4090, -100), 1, -150],
		["landing 3 to 4", Vector2(4170, -150), -1, -200],
		["landing 4 to 5", Vector2(3870, -200), -1, -250],
		["landing 5 to 6", Vector2(3790, -250), 1, -296],
		["landing 6 to the roof landing", Vector2(4070, -296), 1, -336],
	],
	"ward7_freight_canyon": [
		["yard to the first crate", Vector2(400, 0), 1, -48],
		["crate to container A", Vector2(500, -48), 1, -100],
		["container A onto the crate on B", Vector2(770, -100), 1, -148],
		["crate to container C", Vector2(860, -148), 1, -200],
		["yard to the hoist", Vector2(2510, 0), 1, -14, "YardHoist", 0],
		["hoist to the low gantry", Vector2(2650, -170), 1, -170, "YardHoist", 1],
		["low gantry to the crane hoist", Vector2(2890, -170), 1, -180, "CraneHoist", 0],
		["crane hoist to the cab", Vector2(3380, -180), 1, -190, "CraneHoist", 1],
		["cab to the crane walk", Vector2(3600, -190), 1, -244],
		["over the yard crate", Vector2(2980, 0), 1, -50],
		["yard to the gate crate", Vector2(4410, 0), 1, -48],
		["crate to the gate container", Vector2(4510, -48), 1, -100],
	],
	"ward7_cold_store": [
		["floor to shelf 1", Vector2(370, 0), 1, -54],
		["shelf 1 to 2", Vector2(550, -54), 1, -108],
		["shelf 2 to 3", Vector2(760, -108), 1, -162],
		["floor to the drain rail", Vector2(1170, 0), 1, -10, "DrainRail", 0],
		["drain rail to the far floor", Vector2(1450, -10), 1, 0, "DrainRail", 1],
		["floor to shelf 4", Vector2(1610, 0), 1, -54],
		["shelf 4 to 5", Vector2(1790, -54), 1, -108],
		["shelf 5 to 6", Vector2(1990, -108), 1, -162],
		["floor to shelf 7", Vector2(3240, 0), 1, -54],
		["shelf 7 to 8", Vector2(3400, -54), 1, -108],
	],
	"ward7_oath_hall": [
		["floor to beam 1", Vector2(790, 0), 1, -54],
		["beam 1 to 2", Vector2(980, -54), 1, -108],
		["beam 2 to 3", Vector2(1040, -108), -1, -162],
		["beam 3 to 4", Vector2(980, -162), 1, -216],
		["beam 4 to 5", Vector2(1210, -216), 1, -216],
		["floor to the sword rack", Vector2(2760, 0), 1, -54],
	],
}

var failures: Array[String] = []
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


func jump(start: Vector2, dir: float, land_y: float, what: String) -> void:
	input.axis = 0.0
	hero.global_position = start
	hero.velocity = Vector2.ZERO
	await frames(8)
	input.axis = dir
	input.press(&"jump")
	var landed := false
	for i in 150:
		await get_tree().physics_frame
		if i > 6 and hero.is_on_floor():
			landed = true
			break
	input.axis = 0.0
	input.release(&"jump")
	await frames(2)
	check(landed and absf(hero.global_position.y - land_y) < 3.0,
		"%s (landed at %.0f, %.0f)" % [what, hero.global_position.x, hero.global_position.y])


func _run() -> void:
	Party.reset()
	print("Ward-7 areas test")
	for id: String in ROUTES:
		print(id)
		var area: Node2D = load("res://scenes/areas/%s.tscn" % id).instantiate()
		area.get_node("Enemies").free()
		add_child(area)
		hero = HERO.instantiate()
		add_child(hero)
		hero.input = input
		await frames(5)
		var meshes := area.find_children("*", "MeshInstance3D", true, false).size()
		check(meshes >= 20, "loads its 3D set (%d meshes)" % meshes)
		check(area.find_children("*", "OmniLight3D", true, false).size() >= 30, "turns set markers into lights")
		for node in area.get_node("Stage/Lore").get_children():
			check(Party.lore_items.has(node.lore_id), "lore entry '%s' exists" % node.lore_id)
		for node in area.get_node("Stage/Keepsakes").get_children():
			check(Party.get_collectable(node.collectable_id) != null, "collectable '%s' exists" % node.collectable_id)
		area.get_node("Stage/Keepsakes").free()  # picking one up stops the hero for a moment
		for r: Array in ROUTES[id]:
			if r.size() > 4:
				var p: MovingPlatform = area.get_node("Stage/Platforms/" + r[4])
				p.set_cycle_time(0.0 if r[5] == 0 else p.wait_time + p.travel_time)
			await jump(r[1], r[2], r[3], r[0])
		hero.free()
		area.free()
	await _connected()
	print("%d failure(s)" % failures.size())
	Sfx.stop_all()
	await frames(5)
	get_tree().quit(1 if failures.size() else 0)


## The areas as part of the real stage: in by one door and out by the other,
## a fall inside stays inside, and the side quests can be finished.
func _connected() -> void:
	print("inside ward7.tscn")
	Party.reset()
	var stage: Ward7Level = load("res://scenes/levels/ward7.tscn").instantiate()
	add_child(stage)
	hero = stage.hero
	hero.input = input
	input.axis = 0.0
	await frames(10)
	var overlapped: Array[String] = []
	for node in get_tree().get_nodes_in_group(&"cinder_enemy"):
		var e := node as Enemy
		if e == null or not e.uses_gravity:
			continue
		for b in stage._blocks:
			if b.one_way:
				continue
			var r := Rect2(b.global_position, b.size)
			var body := Rect2(e._spawn + Vector2(-9, -50), Vector2(18, 50))
			if r.intersects(body):
				overlapped.append("%s inside %s" % [e.name, b.name])
	check(overlapped.is_empty(), "no Ward-7 enemy spawns inside solid geometry (%s)" % ", ".join(overlapped))
	var row: SideDistrict = stage.get_node("Areas/TenementRow")
	var down: BuildingDoor = stage.get_node("Stage/Doors/StreetDoor1")
	check(down.travel(hero), "the first stairhead leads down")
	await frames(5)
	check(stage.side_area != null and stage.side_area.title == "TENEMENT ROW", "arrives in Tenement Row")
	check(row.get_node("Set3D").visible and not stage.get_node("Set3D/Ward").visible, "only the street's 3D is drawn")
	check(is_equal_approx(row.get_node("Set3D").global_position.y, -row.global_position.y / stage.px_per_metre), "the 3D sits at the street's depth")
	check(row.get_node("Set3D").find_children("*", "AnimatedSprite3D", true, false).size() == 4, "the market people are there")
	var market: Node2D = row.get_node("Stage/Checkpoints/Market")
	hero.global_position = market.global_position
	hero.velocity = Vector2.ZERO
	await frames(20)
	check(stage._side_spawn.is_equal_approx(market.global_position), "the market checkpoint counts")

	for pair in [["InesQuest", ""], ["MotherQuest", "Kite"]]:
		var giver: QuestGiver = row.get_node("Stage/Quests/" + pair[0])
		giver.use()
		check(Party.quests_active.has(giver.quest_id), "%s starts" % giver.quest_id)
	for e in row.get_node("Enemies").get_children():
		e.defeated.emit(e)
	hero.global_position = row.to_global(Vector2(1745, -296))
	hero.velocity = Vector2.ZERO
	await frames(10)
	row.get_node("Stage/Quests/MotherQuest").use()
	check(not row.get_node("People/Mother").awake, "the woman can't wake while the relay is up")
	Party.cleared_missions.append(&"ward7")
	for id in ["InesQuest", "MotherQuest"]:
		var giver: QuestGiver = row.get_node("Stage/Quests/" + id)
		giver.use()
		check(Party.quests_done.has(giver.quest_id), "%s can be finished" % giver.quest_id)
	check(row.get_node("People/Mother").awake, "the woman wakes")

	var up: BuildingDoor = row.get_node("Stage/Doors/Block9RoofDoor")
	check(up.travel(hero), "the top of Block 9 leads back to the roofs")
	await frames(10)
	check(stage.side_area == null and absf(hero.global_position.x - 2110.0) < 30.0 and hero.is_on_floor(), "comes out on the third roof")
	check(stage.get_node("Set3D/Ward").visible, "the rooftops are drawn again")

	await _freight_canyon(stage, row)
	await _cold_store(stage)
	await _oath_hall(stage, row)
	var quests := Party.quest_count(&"ward7")
	check(quests == Vector2i(5, 6), "every side quest but Kuro's own can be finished (%d of %d)" % [quests.x, quests.y])
	for node in stage.find_children("*", "KeepsakePickup", true, false):
		if not node.is_queued_for_deletion():
			Party.mark(node.collectable_id)
	var found := Party.collectable_count(&"ward7")
	check(found.x == found.y, "every charm, core and shard is placed somewhere (%d of %d)" % [found.x, found.y])
	stage.free()


func _freight_canyon(stage: Ward7Level, row: SideDistrict) -> void:
	var yard: SideDistrict = stage.get_node("Areas/FreightCanyon")
	check(row.get_node("Stage/Doors/FreightGate").travel(hero), "the end of the Row leads to the yard")
	await frames(5)
	check(stage.side_area.title == "THE FREIGHT CANYON" and not row.get_node("Set3D").visible, "arrives in the Freight Canyon")
	var dov: QuestGiver = yard.get_node("Stage/Quests/DovQuest")
	dov.use()
	for id in ["Hand1", "Hand2", "Hand3"]:
		hero.global_position = yard.get_node("Stage/Quests/" + id).global_position
		hero.velocity = Vector2.ZERO
		await frames(6)
	dov.use()
	check(Party.quests_done.has(&"ward7_forty_cold") and Party.owned.has(&"docker_grip"), "Dov's quest can be finished and pays out")
	check(yard.get_node("Stage/Doors/CraneLadder").travel(hero), "the ladder leads to the cranes")
	await frames(20)
	check(stage.side_area == null and hero.is_on_floor() and absf(hero.global_position.y + 80.0) < 3.0, "comes out on the last container")


func _cold_store(stage: Ward7Level) -> void:
	var store: SideDistrict = stage.get_node("Areas/ColdStore")
	check(stage.get_node("Areas/FreightCanyon/Stage/Doors/ColdDoor").travel(hero), "the yard leads into the Cold Store")
	await frames(5)
	check(stage.side_area.title == "THE COLD STORE", "arrives in the Cold Store")
	var mina: QuestGiver = store.get_node("Stage/Quests/MinaQuest")
	mina.use()
	for i in 4:
		Party.mark(store.get_node("Stage/Keepsakes/Band%d" % (i + 1)).collectable_id)
	if not Party.cleared_missions.has(&"ward7"):
		Party.cleared_missions.append(&"ward7")
	mina.use()
	check(Party.quests_done.has(&"ward7_four_names") and store.get_node("People/Aiko").awake, "Mina's quest can be finished and Aiko wakes")
	hero.global_position = store.to_global(Vector2(1160, 0))
	hero.velocity = Vector2.ZERO
	await frames(10)
	hero.global_position = store.to_global(Vector2(1190, 60))
	await frames(60)
	check(stage.side_area != null and hero.is_on_floor() and hero.global_position.y > store.global_position.y - 20.0, "falling in the drain puts you back on the edge")
	check(store.get_node("Stage/Doors/KillStairs").travel(hero), "the stairs lead up to the killing floor")
	await frames(20)
	check(stage.side_area == null and hero.is_on_floor() and absf(hero.global_position.y - 200.0) < 3.0, "comes out on the killing floor")


func _oath_hall(stage: Ward7Level, row: SideDistrict) -> void:
	var hall: SideDistrict = stage.get_node("Areas/OathHall")
	check(row.get_node("Stage/Doors/CellarDoor").travel(hero), "Block 9's cellar leads down")
	await frames(5)
	check(stage.side_area.title == "THE OATH HALL", "arrives in the Oath Hall")
	var jiro: QuestGiver = hall.get_node("Stage/Quests/JiroQuest")
	jiro.use()
	Party.mark(&"ward7_mem_oath_tag")
	var arena: AmbushArena = hall.get_node("Stage/Ambushes/OathArena")
	hero.global_position = hall.to_global(Vector2(1930, 0))
	hero.velocity = Vector2.ZERO
	await frames(6)
	check(arena.is_locked(), "the Oathkeeper's fight locks the hall")
	# Bolts and rail beams fired inside a side district must land at the district's world position.
	var bolt_from := hall.to_global(Vector2(2000, -46))
	var test_bolt := Bolt.fire(hall.get_node("Enemies"), bolt_from, Vector2(230, 0), {"damage": 6})
	check(test_bolt.global_position.distance_to(bolt_from) < 1.0,
		"side-district bolts spawn at world position (got %s, expected %s)" % [test_bolt.global_position, bolt_from])
	test_bolt.queue_free()
	var beam_from := hall.to_global(Vector2(2360, -40))
	hero._invulnerable = 0.0
	var hp_before := hero.hp
	var test_beam := RailBeam.fire(hall.get_node("Enemies"), beam_from, Vector2.LEFT, 600.0, null, 14)
	check(test_beam.global_position.distance_to(beam_from) < 1.0 and hero.hp < hp_before,
		"side-district rail beams spawn at world position and hit the hero")
	test_beam.queue_free()
	Party.restore_hp()
	hero.hp = Party.get_hp(hero.hero.id)
	# An enemy knocked or launched outside a locked ambush must be pulled back in.
	var stray: Enemy = hall.get_node("Enemies/OathSamurai")
	stray.global_position = arena.global_position + Vector2(arena.width + 120.0, -400.0)
	await frames(4)
	var stray_x := stray.global_position.x - arena.global_position.x
	check(stray_x >= 0.0 and stray_x <= arena.width and stray.global_position.y >= arena.global_position.y - 360.0,
		"locked ambush gathers stray enemies back inside (at local x=%.0f, dy=%.0f)" % [stray_x, stray.global_position.y - arena.global_position.y])
	for e in hall.get_node("Enemies").get_children():
		if e is Enemy and absf(e.global_position.x - arena.global_position.x - 400.0) < 500.0:
			var lethal := HitInfo.new()
			lethal.damage = 9999
			lethal.breaks_aegis = true
			e.take_hit(lethal)
	await frames(30)
	check(arena.is_cleared(), "beating them opens it again")
	jiro.use()
	check(Party.quests_done.has(&"ward7_unsworn"), "Jiro's quest can be finished")
	check(hall.get_node("Stage/Doors/RoofStairs").travel(hero), "the back stairs lead to the roofs")
	await frames(20)
	check(stage.side_area == null and hero.is_on_floor() and absf(hero.global_position.x - 2880.0) < 30.0, "comes out before the cranes")
