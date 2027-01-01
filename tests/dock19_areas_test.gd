extends Node
## Headless test for Dock 19 (scenes/levels/dock19.tscn) and the four places
## around it (scenes/areas/dock19_*): every jump on their routes is made with
## real inputs, everything placed in them exists, the doors join up and the
## side quests can be finished. The fights are in dock19_fights_test.
## Run:  godot --headless --path . res://tests/dock19_areas_test.tscn

const HERO := preload("res://scenes/heroes/hero.tscn")

## For each scene: where to stand, which way to jump, and the height to land at.
## A jump on or off a moving platform adds its name and which end it waits at.
const ROUTES := {
	"levels/dock19": [
		["yard to the gate crate", Vector2(400, 0), 1, -44],
		["crate to the customs roof", Vector2(490, -44), 1, -94],
		["yard to the stack crate", Vector2(840, 0), 1, -50],
		["crate to the container", Vector2(920, -50), 1, -100],
		["container to gantry 1", Vector2(1180, -100), 1, -150],
		["gantry 1 to gantry 2", Vector2(1405, -150), 1, -150],
		["quay to hoist 1", Vector2(1935, 0), 1, -4, "Hoist1", 0],
		["hoist 1 to the pontoon", Vector2(2375, -4), 1, -20, "Hoist1", 1],
		["pontoon to hoist 2", Vector2(2680, -20), 1, -24, "Hoist2", 0],
		["hoist 2 to the first boom", Vector2(2820, -184), 1, -190, "Hoist2", 1],
		["boom to boom", Vector2(3080, -190), 1, -190],
		["boom to the crane cab", Vector2(3360, -190), 1, -240],
		["cab to hoist 3", Vector2(3580, -240), 1, -230, "Hoist3", 0],
		["hoist 3 to the burning quay", Vector2(3990, -130), 1, -100, "Hoist3", 1],
		["low pontoon to the return hoist", Vector2(3180, 60), 1, 50, "HoistReturn", 0],
		["return hoist up through the boom", Vector2(3300, -140), 0, -190, "HoistReturn", 1],
		["quay to the fire crate", Vector2(5460, 0), 1, -50],
		["fire crate to the container", Vector2(5550, -50), 1, -100],
		["quay to the gangway crate", Vector2(5910, 0), 1, -50],
		["crate to the gangway", Vector2(6005, -50), 1, -56],
		["over the first core crate", Vector2(6740, 200), 1, 150],
		["core crate to core stack", Vector2(6855, 150), 1, 100],
		["hold floor to the low berths", Vector2(7310, 200), 1, 146],
		["low berths to the high ones", Vector2(7440, 146), 1, 92],
		["hold floor to step 1", Vector2(7670, 200), 1, 146],
		["step 1 to step 2", Vector2(7750, 146), 1, 92],
		["step 2 to step 3", Vector2(7830, 92), -1, 38],
		["step 3 to step 4", Vector2(7750, 38), 1, -12],
		["step 4 to the deck", Vector2(7870, -12), 1, -56],
		["hatch: floor to step 1", Vector2(6640, 200), -1, 146],
		["hatch: step 1 to step 2", Vector2(6500, 146), 1, 92],
		["hatch: step 2 to step 3", Vector2(6590, 92), -1, 38],
		["hatch: step 3 to step 4", Vector2(6500, 38), 1, -10],
		["hatch: step 4 to the deck", Vector2(6540, -10), -1, -56],
	],
	"areas/dock19_harbour_row": [
		["street to the net crate", Vector2(620, 0), 1, -44],
		["crate to gallery 1", Vector2(715, -44), 1, -92],
		["gallery 1 to 2", Vector2(920, -92), 1, -146],
		["gallery 2 to 3", Vector2(1000, -146), -1, -200],
		["gallery 3 to 4", Vector2(920, -200), 1, -254],
		["gallery 4 to the loft roof", Vector2(1145, -254), 1, -300],
		["roof to the first net board", Vector2(1445, -300), 1, -300],
		["board to board", Vector2(1645, -300), 1, -300],
		["street to the kitchen crate", Vector2(2400, 0), 1, -54],
		["crate to the store roof", Vector2(2495, -54), 1, -110],
	],
	"areas/dock19_drydock": [
		["floor to stair 1", Vector2(450, 0), 1, -54],
		["stair 1 to 2", Vector2(620, -54), 1, -108],
		["stair 2 to 3", Vector2(700, -108), -1, -162],
		["stair 3 to 4", Vector2(620, -162), 1, -216],
		["stair 4 to 5", Vector2(700, -216), -1, -270],
		["stair 5 to 6", Vector2(620, -270), 1, -324],
		["stair 6 to the ship", Vector2(830, -324), 1, -324],
		["stair 6 to 7", Vector2(700, -324), -1, -378],
		["stair 7 to 8", Vector2(620, -378), 1, -432],
		["stair 8 to 9", Vector2(700, -432), -1, -486],
		["stair 9 to 10", Vector2(620, -486), 1, -540],
		["stair 10 to 11", Vector2(700, -540), -1, -594],
		["stair 11 to the quay", Vector2(490, -594), -1, -620],
		["floor to bow 1", Vector2(1920, 0), 1, -54],
		["bow 1 to 2", Vector2(2070, -54), 1, -108],
		["bow 2 to 3", Vector2(2150, -108), -1, -162],
		["bow 3 to 4", Vector2(2070, -162), 1, -216],
		["bow 4 to 5", Vector2(2150, -216), -1, -270],
		["bow 5 to 6", Vector2(2070, -270), 1, -324],
		["bow 5 to the ship", Vector2(1960, -270), -1, -324],
		["bow 6 to 7", Vector2(2150, -324), -1, -378],
		["bow 7 to 8", Vector2(2070, -378), 1, -432],
		["bow 8 to 9", Vector2(2150, -432), -1, -486],
		["bow 9 to the wheelhouse", Vector2(1960, -486), -1, -486],
	],
	"areas/dock19_sheds": [
		["floor to frame 1", Vector2(440, 0), 1, -54],
		["frame 1 to 2", Vector2(590, -54), 1, -108],
		["frame 2 to the pen walk", Vector2(785, -108), 1, -162],
		["across the lasers", Vector2(1190, -162), 1, -162],
		["floor to the register crate", Vector2(1820, 0), 1, -54],
		["crate to the office roof", Vector2(1915, -54), 1, -110],
		["floor to frame 3", Vector2(2280, 0), 1, -54],
		["frame 3 to 4", Vector2(2410, -54), 1, -108],
	],
	"areas/dock19_light": [
		["breakwater to tier 1", Vector2(940, 0), 1, -54],
		["tier 1 to 2", Vector2(1110, -54), 1, -108],
		["tier 2 to 3", Vector2(1325, -108), 1, -162],
		["tier 3 to 4", Vector2(1410, -162), -1, -216],
		["tier 4 to 5", Vector2(1195, -216), -1, -270],
		["tier 5 to the lift", Vector2(980, -270), -1, -280, "ClockworkLift", 0],
		["lift to tier 6", Vector2(890, -544), 1, -540, "ClockworkLift", 1],
		["tier 6 to 7", Vector2(1110, -540), 1, -594],
		["tier 7 to 8", Vector2(1325, -594), 1, -648],
		["tier 8 to 9", Vector2(1410, -648), -1, -702],
		["tier 9 to 10", Vector2(1195, -702), -1, -756],
		["tier 10 to the gallery", Vector2(1110, -756), 1, -810],
	],
}

var failures: Array[String] = []
var hero: HeroController
var input := ScriptedInput.new()
var stage: Dock19Level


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
	print("Dock 19 areas test")
	for id: String in ROUTES:
		Party.reset()
		print(id)
		var area: Node2D = load("res://scenes/%s.tscn" % id).instantiate()
		var whole_stage := area is Dock19Level
		for path in ["Enemies", "Stage/Story", "Stage/Ambushes", "Stage/Hazards", "Stage/Keepsakes", "Stage/SearchLights"]:
			if area.has_node(path):  # nothing may push the hero off course
				if path == "Stage/Keepsakes":
					for node in area.get_node(path).get_children():
						check(Party.get_collectable(node.collectable_id) != null, "collectable '%s' exists" % node.collectable_id)
				area.get_node(path).free()
		add_child(area)
		if whole_stage:
			hero = (area as Dock19Level).hero
		else:
			hero = HERO.instantiate()
			add_child(hero)
		hero.input = input
		await frames(5)
		var meshes := area.find_children("*", "MeshInstance3D", true, false).size()
		check(meshes >= 20, "loads its 3D set (%d meshes)" % meshes)
		check(area.find_children("*", "OmniLight3D", true, false).size() >= 30, "turns set markers into lights")
		for node in area.get_node("Stage/Lore").get_children():
			check(Party.lore_items.has(node.lore_id), "lore entry '%s' exists" % node.lore_id)
		for r: Array in ROUTES[id]:
			if r.size() > 4:
				var p: MovingPlatform = area.get_node("Stage/Platforms/" + r[4])
				p.set_cycle_time(0.0 if r[5] == 0 else p.wait_time + p.travel_time)
			await jump(r[1], r[2], r[3], r[0])
		if not whole_stage:
			hero.free()
		area.free()
	await _connected()
	print("%d failure(s)" % failures.size())
	Sfx.stop_all()
	await frames(5)
	get_tree().quit(1 if failures.size() else 0)


func use(area: SideDistrict, node: String) -> void:
	(area.get_node("Stage/Quests/" + node) as Interactable).use()


func done(id: StringName) -> void:
	check(Party.quests_done.has(id), "'%s' can be finished" % id)


## Beat everyone in an ambush, after walking into it.
func fight(area: SideDistrict, node: String, what: String) -> void:
	var arena: AmbushArena = area.get_node("Stage/Ambushes/" + node)
	hero.global_position = arena.global_position + Vector2(arena.trigger_offset + 20.0, 0)
	hero.velocity = Vector2.ZERO
	await frames(6)
	check(arena.is_locked(), "%s locks" % what)
	for e in area.get_node("Enemies").get_children():
		if e is Enemy and arena.global_position.x < e.global_position.x and e.global_position.x < arena.global_position.x + arena.width:
			var lethal := HitInfo.new()
			lethal.damage = 9999
			lethal.breaks_aegis = true
			e.take_hit(lethal)
	await frames(30)
	check(arena.is_cleared(), "winning opens it again")


func travel(door: Node, where: String) -> void:
	check((door as BuildingDoor).travel(hero), "the way to %s works" % where)
	await frames(15)
	var title := stage.side_area.title if stage.side_area else "the docks"
	check(title.to_lower() == where.to_lower() and hero.is_on_floor(), "arrives at %s (%s)" % [where, title])


## The whole ward as one: round trip through every door, and all five quests.
func _connected() -> void:
	print("inside dock19.tscn")
	Party.reset()
	stage = load("res://scenes/levels/dock19.tscn").instantiate()
	stage.get_node("Stage/Story").free()
	add_child(stage)
	hero = stage.hero
	hero.input = input
	input.axis = 0.0
	await frames(10)
	var row: SideDistrict = stage.get_node("Areas/HarbourRow")
	var dry: SideDistrict = stage.get_node("Areas/Drydock")
	var sheds: SideDistrict = stage.get_node("Areas/QuarantineSheds")
	var light: SideDistrict = stage.get_node("Areas/HarbourLight")
	hero._invulnerable = 9999.0

	await travel(stage.get_node("Stage/Doors/RowDoor"), row.get_node("Stage/Areas").get_child(0).title)
	check(row.get_node("Set3D").visible and not stage.get_node("Set3D/Ward").visible, "only the Row's 3D is drawn")
	for id in ["BramQuest", "MarekQuest", "ToveQuest"]:
		use(row, id)
	for id in ["Lamp1", "Lamp2", "Lamp3"]:
		use(row, id)
	check(Party.quests_active.size() == 3, "three quests start on the Row")

	await travel(row.get_node("Stage/Doors/SlipDoor"), dry.get_node("Stage/Areas").get_child(0).title)
	use(dry, "SefaQuest")
	for id in ["JossLocker", "RuyFlask"]:
		use(dry, id)
	await fight(dry, "DockFight", "the dock floor")
	for id in ["PlateBram", "PlateInga", "PlateJoss", "PlateSefa"]:
		Party.mark(dry.get_node("Stage/Keepsakes/" + id).collectable_id)
	use(dry, "SefaQuest")
	done(&"dock19_hull_names")

	await travel(dry.get_node("Stage/Doors/OutfallDoor"), sheds.get_node("Stage/Areas").get_child(0).title)
	use(sheds, "IlseQuest")
	for id in ["IlseFlask", "Register", "Heater1", "Heater2"]:
		use(sheds, id)
	check(Party.has_mark(&"wick_father_shipped"), "the register says where Wick's father went")
	await fight(sheds, "BayFight", "the loading bay")
	use(sheds, "IlseQuest")
	check(not sheds.get_node("People/Ama").awake, "Ama can't wake while the relay is up")
	Party.cleared_missions.append(&"dock19")
	use(sheds, "IlseQuest")
	done(&"dock19_left_behind")
	check(sheds.get_node("People/Ama").awake, "Ama wakes")

	await travel(sheds.get_node("Stage/Doors/QuayDoor"), "the docks")
	check(stage.get_node("Set3D/Ward").visible, "the docks are drawn again")
	await travel(stage.get_node("Stage/Doors/RowDoor"), row.get_node("Stage/Areas").get_child(0).title)
	await travel(row.get_node("Stage/Doors/BreakwaterDoor"), light.get_node("Stage/Areas").get_child(0).title)
	for id in ["AgdaFlask", "GreatLight"]:
		use(light, id)
	await travel(light.get_node("Stage/Doors/CableDoor"), "the docks")
	check(absf(hero.global_position.y + 240.0) < 4.0, "the cable ends at Crane Four's cab")
	(stage.get_node("Stage/Quests/JossCab") as Interactable).use()
	await travel(stage.get_node("Stage/Doors/CabCable"), light.get_node("Stage/Areas").get_child(0).title)
	for id in ["BramQuest", "MarekQuest", "ToveQuest"]:
		use(row, id)
	for id: StringName in [&"dock19_by_hand", &"dock19_kettle", &"dock19_evening_boat"]:
		done(id)
	check(row.get_node("People/Nell").awake, "Nell wakes")

	var quests := Party.quest_count(&"dock19")
	check(quests.x == quests.y and quests.y == 5, "all 5 side quests can be finished (%d of %d)" % [quests.x, quests.y])
	for node in stage.find_children("*", "KeepsakePickup", true, false):
		if not node.is_queued_for_deletion():
			Party.mark(node.collectable_id)
	var found := Party.collectable_count(&"dock19")
	check(found.x == found.y and found.y == 15, "every tally, core, stamp and shard is placed somewhere (%d of %d)" % [found.x, found.y])

	# Into the water: back to the last safe ground, not lost.
	stage.get_node("Enemies").free()
	stage._enter_area(null)
	stage._inside_building = false
	stage._restore_camera_bounds()
	hero.global_position = Vector2(2560, -20)
	hero.velocity = Vector2.ZERO
	await frames(20)
	hero.global_position = Vector2(2850, 100)
	await frames(150)
	check(hero.is_on_floor() and absf(hero.global_position.x - 2560.0) < 200.0, "falling in the water puts you back on the pontoon")
	stage.free()
