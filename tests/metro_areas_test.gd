extends Node
## Headless test for the flooded metro (scenes/levels/flooded_metro.tscn) and
## the four places around it (scenes/areas/metro_*): every jump on their routes
## is made with real inputs, everything placed in them exists, the doors join
## up, the star paths appear with Astral Sight and not before, and the side
## quests can be finished. The fights are in metro_fights_test.
## Run:  godot --headless --path . --fixed-fps 60 res://tests/metro_areas_test.tscn

const HERO := preload("res://scenes/heroes/hero.tscn")

## For each scene: where to stand, which way to jump, and the height to land at.
## A jump on or off a moving platform adds its name and which end it waits at.
const ROUTES := {
	"levels/flooded_metro": [
		["floor to the lost suitcase", Vector2(380, 0), 1, -44],
		["suitcase to the kiosk roof", Vector2(500, -44), 1, -94],
		["over the first barrier", Vector2(1170, 0), 1, -46],
		["barrier to the sign", Vector2(1262, -46), 1, -100],
		["sign to sign", Vector2(1440, -100), 1, -152],
		["platform to car A", Vector2(2550, 120), 1, 110],
		["car A to car B", Vector2(2945, 110), 1, 60],
		["car B to the walkway", Vector2(3278, 60), 1, 10],
		["walkway to the gantry", Vector2(3510, 10), 1, -40],
		["gantry to the hoist", Vector2(3750, -40), 1, -36, "HoistFar", 0],
		["hoist to the tunnel", Vector2(4130, 70), 1, 80, "HoistFar", 1],
		["car C to the return hoist", Vector2(3630, 160), 1, 150, "HoistReturn", 0],
		["return hoist to the gantry", Vector2(3710, -28), 0, -40, "HoistReturn", 1],
		["tunnel to the car step", Vector2(4840, 80), 1, 32],
		["car step to the roof", Vector2(4960, 32), 1, -22],
		["server hall to rack 1", Vector2(6290, 200), 1, 146],
		["rack 1 to 2", Vector2(6445, 146), 1, 92],
		["rack 2 to 3", Vector2(6625, 92), 1, 38],
		["rack 3 to the loft", Vector2(6812, 38), 1, -16],
		["back step 1", Vector2(8925, 200), 1, 146],
		["back step 2", Vector2(9030, 146), 1, 92],
		["back step 3", Vector2(9130, 92), 1, 38],
		["back step to the floor", Vector2(9230, 38), 1, -16],
		["floor to star 1", Vector2(9370, -16), 1, -70],
		["star 1 to 2", Vector2(9500, -70), 1, -124],
		["star 2 to 3", Vector2(9670, -124), 1, -178],
		["star 3 to 4", Vector2(9840, -178), 1, -232],
		["star 4 to the nook", Vector2(9950, -232), 1, -286],
	],
	"areas/metro_concourse": [
		["floor to the bath crate", Vector2(865, 0), 1, -48],
		["crate to the soup stall", Vector2(975, -48), 1, -100],
		["stall to stall", Vector2(1160, -100), 1, -154],
		["stall to the mezzanine", Vector2(1370, -154), 1, -208],
		["mezzanine to clock step 1", Vector2(2410, -208), 1, -262],
		["clock step 1 to 2", Vector2(2480, -262), -1, -316],
		["clock step 2 to the ledge", Vector2(2320, -316), -1, -364],
	],
	"areas/metro_pumps": [
		["floor to tier 1", Vector2(380, 0), 1, -54],
		["tier 1 to 2", Vector2(590, -54), 1, -108],
		["tier 2 to 3", Vector2(660, -108), -1, -162],
		["tier 3 to 4", Vector2(590, -162), 1, -216],
		["tier 4 to 5", Vector2(660, -216), -1, -270],
		["tier 5 to 6", Vector2(590, -270), 1, -324],
		["tier 6 to 7", Vector2(660, -324), -1, -378],
		["tier 7 to 8", Vector2(590, -378), 1, -432],
		["tier 8 to 9", Vector2(660, -432), -1, -486],
		["tier 9 to 10", Vector2(590, -486), 1, -540],
		["tier 10 to 11", Vector2(660, -540), -1, -594],
		["tier 11 to 12", Vector2(590, -594), 1, -648],
		["tier 12 to 13", Vector2(660, -648), -1, -702],
		["tier 13 to 14", Vector2(590, -702), 1, -756],
		["tier 14 to 15", Vector2(660, -756), -1, -810],
		["tier 15 to the landing", Vector2(430, -810), -1, -860],
		["tier 4 to pipe walk 1", Vector2(820, -216), 1, -216],
		["tier 8 to pipe walk 2", Vector2(820, -432), 1, -432],
		["tier 12 to pipe walk 3", Vector2(820, -648), 1, -648],
		["pipe walk to star 1", Vector2(1250, -648), 1, -692],
		["star 1 to 2", Vector2(1390, -692), 1, -730],
		["star 2 to the ledge", Vector2(1510, -730), 1, -756],
	],
	"areas/metro_robing": [
		["seat 1", Vector2(525, 0), 1, -46],
		["seat to rack 1", Vector2(660, -46), 1, -98],
		["rack 1 to 2", Vector2(900, -98), 1, -150],
		["seat 2", Vector2(1385, 0), 1, -46],
		["seat 2 to the vestry rack", Vector2(1522, -46), 1, -98],
		["vestry rack to the high one", Vector2(1800, -98), 1, -150],
		["seat 3", Vector2(2215, 0), 1, -46],
		["seat 3 to rack 3", Vector2(2350, -46), 1, -98],
	],
	"areas/metro_halt": [
		["floor to the bench", Vector2(605, 0), 1, -48],
		["bench to the kiosk", Vector2(730, -48), 1, -102],
		["kiosk to the arch", Vector2(940, -102), 1, -156],
		["arch to the balcony", Vector2(1150, -156), 1, -208],
		["balcony to the high step", Vector2(1770, -208), 1, -258],
		["high step to star 1", Vector2(1950, -258), 1, -296],
		["star 1 to 2", Vector2(2100, -296), 1, -330],
		["star 2 to the star balcony", Vector2(2290, -330), 1, -352],
	],
}

var failures: Array[String] = []
var hero: HeroController
var input := ScriptedInput.new()
var stage: FloodedMetroLevel


func _ready() -> void:
	StoryScene.openings = false
	Party.join(&"sakura")
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Wait until the hero stands still and can move again. The number of frames
## varies: hit-stop runs on the real clock, so a fast machine fits more in.
func settle() -> void:
	await frames(2)
	for i in 600:
		if hero.is_on_floor() and hero.state == HeroController.State.MOVE and not GameFeel.is_frozen():
			break
		await frames(1)
	await frames(2)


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
	print("Flooded metro areas test")
	for id: String in ROUTES:
		Party.reset()
		print(id)
		Party.mark(AstralSight.MARK)  # so the star paths are there to walk
		var area: Node2D = load("res://scenes/%s.tscn" % id).instantiate()
		var whole_stage := area is FloodedMetroLevel
		_captions(area)
		for path in ["Enemies", "Stage/Story", "Stage/Ambushes", "Stage/Hazards", "Stage/Keepsakes", "Stage/BossArena", "ChoirTrap"]:
			if area.has_node(path):  # nothing may push the hero off course
				if path == "Stage/Keepsakes":
					for node in area.get_node(path).get_children():
						check(Party.get_collectable(node.collectable_id) != null, "collectable '%s' exists" % node.collectable_id)
				area.get_node(path).free()
		add_child(area)
		if whole_stage:
			hero = (area as FloodedMetroLevel).hero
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
			if e is ChoirZealot:
				(e as ChoirZealot).surface()
			e.take_hit(lethal)
	await frames(30)
	check(arena.is_cleared(), "winning opens it again")


func travel(door: Node, where: String) -> void:
	check((door as BuildingDoor).travel(hero), "the way to %s works" % where)
	await settle()
	var title := stage.side_area.title if stage.side_area else "the station"
	check(title.to_lower() == where.to_lower() and hero.is_on_floor(), "arrives at %s (%s)" % [where, title])


## The whole ward as one: a trip through every door, the star paths, and all
## five quests.
func _connected() -> void:
	print("inside flooded_metro.tscn")
	Party.reset()
	stage = load("res://scenes/levels/flooded_metro.tscn").instantiate()
	stage.get_node("Stage/Story").free()
	add_child(stage)
	hero = stage.hero
	hero.input = input
	input.axis = 0.0
	await frames(10)
	var conc: SideDistrict = stage.get_node("Areas/DryConcourse")
	var pumps: SideDistrict = stage.get_node("Areas/PumpRooms")
	var cars: SideDistrict = stage.get_node("Areas/RobingCars")
	var halt: SideDistrict = stage.get_node("Areas/MeridianHalt")
	hero._invulnerable = 9999.0

	# Before Astral Sight the stars hold nobody and say nothing.
	var star: StarPlatform = stage.get_node("Stage/Stars/Star1")
	check(star.collision_layer == 0, "a star ledge can't be stood on yet")
	use(conc, "IvesQuest")
	check(not (pumps.get_node("Stage/Quests/StarPumps") as Interactable).usable(), "the scratched stars can't be read yet")
	check(not (stage.get_node("Stage/Doors/HaltStair") as BuildingDoor).travel(hero), "the stair behind the shrine is bolted from this side")

	await travel(stage.get_node("Stage/Doors/ConcourseDoor"), title_of(conc))
	check(conc.get_node("Set3D").visible and not stage.get_node("Set3D/Ward").visible, "only the Concourse's 3D is drawn")
	use(conc, "OttaQuest")
	use(conc, "RemyQuest")
	use(conc, "SpeakerMezz")

	await travel(conc.get_node("Stage/Doors/WaterStair"), title_of(pumps))
	use(pumps, "PellQuest")
	check(Party.quests_active.size() == 4, "four quests start (%d)" % Party.quests_active.size())
	use(pumps, "Valve1")
	check(not Party.has_mark(&"metro_valve_1"), "the valves wait until the pump floor is clear")
	await fight(pumps, "PumpFight", "the pump floor")
	use(pumps, "Valve2")
	check(not Party.has_mark(&"metro_valve_2"), "the valves go lowest first")
	var core: Node2D = stage.get_node("Stage/Keepsakes/CoreLow")
	check(not core.visible, "the core under car C is under water")
	for id in ["Valve1", "Valve2", "Valve3"]:
		use(pumps, id)
	await frames(3)
	check(core.visible, "low water shows it")
	use(pumps, "PellQuest")
	done(&"metro_low_water")

	await travel(pumps.get_node("Stage/Doors/HaltTunnel"), title_of(halt))
	use(halt, "LineLever")
	check(not Party.has_mark(&"metro_line_4_powered"), "the lever is dead without the breakers")
	for id in ["SpeakerHalt", "Breaker1", "Breaker2"]:
		use(halt, id)
	await fight(halt, "LineFight", "the Line 4 platform")
	use(halt, "LineLever")
	check(Party.has_mark(&"metro_line_4_powered"), "Line 4 has power")

	await travel(halt.get_node("Stage/Doors/RobingDoor"), title_of(cars))
	use(cars, "MarnQuest")
	use(cars, "SpeakerCar")
	for id in ["ReedKitchen", "ReedSong", "ReedName"]:
		Party.mark(cars.get_node("Stage/Keepsakes/" + id).collectable_id)
	use(cars, "MarnQuest")
	done(&"metro_what_he_gave")
	check(cars.get_node("People/Davi").awake, "Davi wakes")
	await travel(cars.get_node("Stage/Doors/TunnelDoor"), "the station")
	check(stage.get_node("Set3D/Ward").visible, "the station is drawn again")

	await travel(stage.get_node("Stage/Doors/PumpHatch"), title_of(pumps))
	await travel(pumps.get_node("Stage/Doors/HaltTunnel"), title_of(halt))
	await travel(halt.get_node("Stage/Doors/ShrineStair"), "the station")
	await travel(stage.get_node("Stage/Doors/HaltStair"), title_of(halt))

	Party.mark(AstralSight.MARK)
	check(star.collision_layer != 0, "with Astral Sight the star ledge holds")
	use(pumps, "StarPumps")
	use(cars, "StarRobing")
	use(halt, "StarHalt")
	for id in ["OttaQuest", "RemyQuest", "IvesQuest"]:
		use(conc, id)
	for id: StringName in [&"metro_last_call", &"metro_line_four", &"metro_ceiling"]:
		done(id)

	var quests := Party.quest_count(&"flooded_metro")
	check(quests.x == quests.y and quests.y == 5, "all 5 side quests can be finished (%d of %d)" % [quests.x, quests.y])
	for node in stage.find_children("*", "KeepsakePickup", true, false):
		if not node.is_queued_for_deletion():
			Party.mark(node.collectable_id)
	var found := Party.collectable_count(&"flooded_metro")
	check(found.x == found.y and found.y >= 12, "every ticket, reed, stamp and core is placed somewhere (%d of %d)" % [found.x, found.y])

	(stage.get_node("Stage/Quests/FloodGate") as Interactable).use()
	check((stage.get_node("Stage/Exits/CinderTunnel") as WardDoor).open(), "the wheel opens the tunnel to Cinder-Ward")

	# Into the black water: back to the last safe ground, not lost.
	stage.get_node("Enemies").free()
	stage._enter_area(null)
	stage._inside_building = false
	stage._restore_camera_bounds()
	hero.global_position = Vector2(2780, 110)
	hero.velocity = Vector2.ZERO
	await settle()
	check(stage.last_safe_floor.is_equal_approx(hero.global_position), "the car counts as safe ground")
	hero.global_position = Vector2(3335, 200)
	await settle()
	check(hero.is_on_floor() and absf(hero.global_position.x - 2780.0) < 220.0, "falling in the water puts you back on a car (%.0f)" % hero.global_position.x)
	stage.free()


func title_of(area: SideDistrict) -> String:
	return area.get_node("Stage/Areas").get_child(0).title


## A caption holds two lines. Anything longer would lose its end.
func _captions(area: Node) -> void:
	var font := ThemeDB.get_project_theme().default_font if ThemeDB.get_project_theme() else ThemeDB.fallback_font
	var line_h := font.get_multiline_string_size("A", HORIZONTAL_ALIGNMENT_LEFT, -1, 8).y
	var width := StoryCaption.BOX.size.x - 18
	var long: Array[String] = []
	for node in [area] + area.find_children("*", "", true, false):
		for p in node.get_property_list():
			if p["type"] == TYPE_PACKED_STRING_ARRAY and p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
				for line: String in node.get(p["name"]):
					if font.get_multiline_string_size(line.substr(line.find(":") + 1).strip_edges(), HORIZONTAL_ALIGNMENT_LEFT, width, 8).y > line_h * 2.5:
						long.append(line)
	check(long.is_empty(), "every line of talk fits its caption %s" % [long if long else ""])
