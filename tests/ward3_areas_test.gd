extends Node
## Headless test for Ward-3 (scenes/levels/ward3.tscn) and the places around it
## (scenes/areas/ward3_*): every jump on their routes is made with real inputs,
## everything placed in them exists, the Time Scar keeps its rules (pockets,
## hanging debris, pylons), nothing in it is violet, and the three side quests
## and both contracts can be finished. The fights are in ward3_fights_test.
## Run:  godot --headless --path . --fixed-fps 60 res://tests/ward3_areas_test.tscn

const HERO := preload("res://scenes/heroes/hero.tscn")

## For each scene: where to stand, which way to jump, and the height to land at.
const ROUTES := {
	"levels/ward3": [
		["over the first barricade", Vector2(510, 0), 1, -46],
		["crate to the van's roof", Vector2(1020, 0), 1, -48],
		["onto the van", Vector2(1130, -48), 1, -100],
		["van to the bus shelter", Vector2(1400, -100), 1, -150],
		["skip step", Vector2(1860, 0), 1, -48],
		["skip step to the skip", Vector2(1970, -48), 1, -100],
		["skip to the fire escape", Vector2(2145, -100), 1, -152],
		["fire escape to the next", Vector2(2365, -152), 1, -204],
		["crate by the bus", Vector2(2585, 0), 1, -50],
		["onto the bus", Vector2(2680, -50), 1, -104],
		["bus to the balcony", Vector2(3040, -104), 1, -156],
		["balcony 1 to 2", Vector2(3255, -156), 1, -208],
		["balcony 2 to 3", Vector2(3325, -208), -1, -260],
		["balcony 3 to 4", Vector2(3255, -260), 1, -312],
		["intake crate", Vector2(4560, 0), 1, -48],
		["crate to the gantry", Vector2(4690, -48), 1, -102],
		["gantry to the high gantry", Vector2(4925, -102), 1, -156],
		["rim to the first debris", Vector2(6285, 0), 1, -24],
		["debris to the slab", Vector2(6445, -24), 1, 20],
		["slab to the second debris", Vector2(6655, 20), 1, -30],
		["second debris to the third", Vector2(6815, -30), 1, -66],
		["third debris to the big slab", Vector2(6975, -66), 1, -20],
		["big slab to the last debris", Vector2(7205, -20), 1, -52],
		["last debris to the crossing", Vector2(7375, -52), 1, 0],
		["onto the rubble", Vector2(8210, 0), 1, -48],
		["rubble to somebody's floor", Vector2(8335, -48), 1, -102],
		["one floor to the next", Vector2(8525, -102), 1, -156],
		["up the back step", Vector2(10540, 108), 1, 54],
		["and into the yard", Vector2(10650, 54), 1, 0],
		["yard crate", Vector2(10910, 0), 1, -48],
		["crate to the stair", Vector2(11020, -48), 1, -102],
		["stair to the monorail gate", Vector2(11130, -102), 1, -156],
	],
	"areas/ward3_tenements": [
		["floor to the washtub", Vector2(390, 0), 1, -48],
		["washtub to walkway 1", Vector2(510, -48), 1, -102],
		["walkway 1 to the porch", Vector2(955, -102), 1, -156],
		["porch to walkway 2", Vector2(1155, -156), 1, -208],
		["walkway 2 to the landing", Vector2(1705, -208), 1, -262],
		["landing to walkway 3", Vector2(1775, -262), -1, -314],
		["walkway 3 to the porch", Vector2(1255, -314), -1, -368],
		["porch to the roof", Vector2(1085, -368), -1, -420],
	],
	"areas/ward3_exchange": [
		["floor to the desk", Vector2(460, 0), 1, -48],
		["desk to the step", Vector2(585, -48), 1, -102],
		["step to the gallery", Vector2(755, -102), 1, -156],
		["gallery to the stair", Vector2(1505, -156), 1, -208],
		["stair to the loft", Vector2(1585, -208), -1, -262],
	],
	"areas/ward3_school": [
		["floor to the desks", Vector2(520, 0), 1, -48],
		["desks to the low shelf", Vector2(645, -48), 1, -102],
		["low shelf to the lockers", Vector2(835, -102), 1, -156],
		["lockers to the top corridor", Vector2(1035, -156), 1, -208],
		["corridor to the attic step", Vector2(1835, -208), 1, -262],
		["attic step to the attic", Vector2(1905, -262), -1, -314],
	],
	"areas/ward3_post": [
		["floor to the crate", Vector2(320, 0), 1, -48],
		["crate to the rack", Vector2(445, -48), 1, -102],
		["rack to the deck", Vector2(625, -102), 1, -156],
	],
}

var failures: Array[String] = []
var hero: HeroController
var input := ScriptedInput.new()
var stage: Ward3Level


func _ready() -> void:
	StoryScene.openings = false
	Party.join(&"sakura")
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Wait until the hero stands still and can move again.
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
	await settle()
	await frames(16)  # a long drop leaves heavy legs for a moment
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
	print("Ward-3 areas test")
	for id: String in ROUTES:
		Party.reset()
		print(id)
		var area: Node2D = load("res://scenes/%s.tscn" % id).instantiate()
		var whole_stage := area is Ward3Level
		_captions(area)
		for path in ["Enemies", "Stage/Story", "Stage/Ambushes", "Stage/Hazards", "Stage/BossArena", "ChronoFight"]:
			if area.has_node(path):  # nothing may push the hero off course
				area.get_node(path).free()
		if whole_stage:
			area.get_node("Relay").position.y -= 5000.0  # reaching it would end the chapter
			# The pockets hold the slabs that were just taken out.
			for pocket in area.find_children("Pocket*", "StasisPocket", true, false):
				pocket.holds = [] as Array[NodePath]
		for node in area.find_children("*", "KeepsakePickup", true, false):
			check(Party.get_collectable(node.collectable_id) != null, "collectable '%s' exists" % node.collectable_id)
		add_child(area)
		if whole_stage:
			hero = (area as Ward3Level).hero
		else:
			hero = HERO.instantiate()
			add_child(hero)
		hero.input = input
		await frames(5)
		var meshes := area.find_children("*", "MeshInstance3D", true, false).size()
		check(meshes >= 20, "loads its 3D set (%d meshes)" % meshes)
		check(area.find_children("*", "OmniLight3D", true, false).size() >= 15, "turns set markers into lights")
		if area.has_node("Stage/Lore"):
			for node in area.get_node("Stage/Lore").get_children():
				check(Party.lore_items.has(node.lore_id), "lore entry '%s' exists" % node.lore_id)
		for r: Array in ROUTES[id]:
			for debris: DebrisPlatform in area.find_children("*", "DebrisPlatform", true, false):
				debris.set_cycle_time(0.0)
			await jump(r[1], r[2], r[3], r[0])
		if whole_stage:
			await _scar(area)
		else:
			hero.free()
		area.free()
	await _connected()
	print("%d failure(s)" % failures.size())
	Sfx.stop_all()
	await frames(5)
	get_tree().quit(1 if failures.size() else 0)


## The Time Scar's rules.
func _scar(level: Ward3Level) -> void:
	print("the Time Scar")
	check(StasisPocket.EMERALD.is_equal_approx(Color("34d399")), "the Scar is emerald")
	var debris: DebrisPlatform = level.get_node("Stage/Platforms/Debris1")
	debris.set_cycle_time(debris.solid_time + 0.1)
	check(not debris.solid and debris.collision_layer == 0, "hanging debris goes")
	debris.set_cycle_time(debris.solid_time - 0.1)
	check(debris.solid and debris.about_to_go(), "and shakes before it does")
	var pylon: ContainmentPylon = level.get_node("Stage/Scar/Pylon1")
	var blow := HitInfo.new()
	blow.damage = 10
	blow.source = hero
	pylon.take_hit(blow)
	debris.set_cycle_time(debris.solid_time + 0.1)
	check(debris.settled and debris.solid and Party.has_mark(&"ward3_pylon1"), "striking its pylon settles it for good")

	var pocket: StasisPocket = level.get_node("Stage/Scar/Pocket1")
	pocket.set_cycle_time(0.0)
	check(pocket.on and pocket.has(pocket.global_position), "a pocket opens")
	pocket.set_cycle_time(pocket.on_time + 0.1)
	check(not pocket.on, "and closes")
	pocket.set_cycle_time(0.0)
	var shot := Bolt.fire(level, pocket.global_position - Vector2(pocket.radius + 30.0, 0), Vector2(300, 0), {"damage": 1, "source": level})
	var x := shot.global_position.x
	await frames(12)
	var free := shot.global_position.x - x
	for i in 10:
		pocket.set_cycle_time(0.2)
		await frames(1)
	x = shot.global_position.x
	for i in 12:
		pocket.set_cycle_time(0.2)
		await frames(1)
	check(is_instance_valid(shot) and shot.global_position.x - x < free * 0.5, "an enemy shot crawls through it")
	hero.slow_down(0.5, 0.5)
	check(hero.is_slowed(), "stopped time slows a hero")
	await frames(40)
	check(not hero.is_slowed(), "and lets go again")

	# Into the Scar: back on the last safe ground.
	hero._invulnerable = 0.0
	hero.global_position = Vector2(6150, 0)
	hero.velocity = Vector2.ZERO
	await settle()
	hero.global_position = Vector2(6470, 200)
	await settle()
	check(hero.is_on_floor() and hero.global_position.x < 6300.0, "falling in puts you back on the rim (%.0f)" % hero.global_position.x)


func use(area: Node, node: String) -> void:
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
	for i in 60:
		for e in area.get_node("Enemies").get_children():
			if e is Enemy and e.state != Enemy.State.DEAD and arena.global_position.x < e.global_position.x and e.global_position.x < arena.global_position.x + arena.width:
				var lethal := HitInfo.new()
				lethal.damage = 9999
				lethal.breaks_aegis = true
				lethal.source = hero
				e.take_hit(lethal)
		await frames(5)
		if arena.is_cleared():
			break
	check(arena.is_cleared(), "winning opens it again")


func travel(door: Node, where: String) -> void:
	check((door as BuildingDoor).travel(hero), "the way to %s works" % where)
	await settle()
	var title := stage.side_area.title if stage.side_area else "the street"
	check(title.to_lower() == where.to_lower() and hero.is_on_floor(), "arrives at %s (%s)" % [where, title])


## The whole ward as one: every door, the three quests, both contracts.
func _connected() -> void:
	print("inside ward3.tscn")
	Party.reset()
	for id: StringName in [&"city_centre", &"ward3"]:
		Party.cleared_missions.append(id)
	await _open()
	var homes: SideDistrict = stage.get_node("Areas/Tenements")
	var exchange: SideDistrict = stage.get_node("Areas/Exchange")
	var school: SideDistrict = stage.get_node("Areas/School")
	var post: SideDistrict = stage.get_node("Areas/Post")

	check(not (stage.get_node("Stage/Doors/WalkwayDoor") as BuildingDoor).travel(hero), "the tenements' far door is bolted from the square")
	await travel(stage.get_node("Stage/Doors/TenementDoor"), title_of(homes))
	check(homes.get_node("Set3D").visible and not stage.get_node("Set3D/Ward").visible, "only the walkways' 3D is drawn")
	use(homes, "OyamaQuest")
	await travel(homes.get_node("Stage/Doors/SquareDoor"), "the street")
	await travel(stage.get_node("Stage/Doors/WalkwayDoor"), title_of(homes))
	await travel(homes.get_node("Stage/Doors/StreetDoor"), "the street")

	await travel(stage.get_node("Stage/Doors/ExchangeDoor"), title_of(exchange))
	use(exchange, "Patch")
	check(not Party.has_mark(&"ward3_exchange_patched"), "the line can't be patched before anybody asks")
	use(exchange, "TomoeQuest")
	use(exchange, "Patch")
	check(not Party.has_mark(&"ward3_exchange_patched"), "nor while the junctions are down")
	use(homes, "Trunk1")
	await travel(exchange.get_node("Stage/Doors/StreetDoor"), "the street")

	await travel(stage.get_node("Stage/Doors/SchoolDoor"), title_of(school))
	use(school, "HaneQuest")
	var clock: StoppedClock = school.get_node("Stage/Quests/HallClock")
	check(not clock.going(), "the school clock has stopped")
	use(school, "Trunk2")
	use(school, "Bell")
	check(not Party.has_mark(&"ward3_bell"), "the bell waits for all three slips")
	for id: StringName in [&"ward3_slip_1", &"ward3_slip_2", &"ward3_slip_3"]:
		Party.mark(id)
	use(school, "Bell")
	use(school, "HaneQuest")
	done(&"ward3_thirty_names")
	check(clock.going(), "and then the clock goes")
	await travel(school.get_node("Stage/Doors/GateDoor"), "the street")

	use(exchange, "Patch")
	use(exchange, "TomoeQuest")
	done(&"ward3_ringing_box")
	for i in 4:
		use(stage, "Van%d" % (i + 1))
	use(homes, "OyamaQuest")
	done(&"ward3_blankets")

	# The Courier Board's two. Contracts are taken in the bunker, so the ward loads again.
	check(not post.has_node("Enemies/ContainmentWarden"), "the Warden isn't at Post 1 before the contract")
	stage.free()
	for id: StringName in [&"board_ward3_sweep", &"board_ward3_warden"]:
		check(Party.start_quest(id), "contract '%s' can be taken" % id)
	await _open()
	homes = stage.get_node("Areas/Tenements")
	exchange = stage.get_node("Areas/Exchange")
	school = stage.get_node("Areas/School")
	post = stage.get_node("Areas/Post")
	check(post.has_node("Enemies/ContainmentWarden"), "and is there after it")
	await travel(stage.get_node("Stage/Doors/TenementDoor"), title_of(homes))
	await fight(homes, "Squad", "the walkways' yard")
	await travel(homes.get_node("Stage/Doors/StreetDoor"), "the street")
	await travel(stage.get_node("Stage/Doors/ExchangeDoor"), title_of(exchange))
	await fight(exchange, "Tap", "the exchange floor")
	await travel(exchange.get_node("Stage/Doors/StreetDoor"), "the street")
	await travel(stage.get_node("Stage/Doors/SchoolDoor"), title_of(school))
	await fight(school, "Holdouts", "the school hall")
	await travel(school.get_node("Stage/Doors/GateDoor"), "the street")
	await travel(stage.get_node("Stage/Doors/PostDoor"), title_of(post))
	await fight(post, "Warden", "Containment Post 1")
	await frames(60)
	for id: StringName in [&"board_ward3_sweep", &"board_ward3_warden"]:
		check(Party.quest_ready(id), "contract '%s' can be handed in" % id)

	for node in stage.find_children("*", "KeepsakePickup", true, false):
		if not node.is_queued_for_deletion():
			Party.mark(node.collectable_id)
	var found := Party.collectable_count(&"ward3")
	check(found.x == found.y and found.y >= 13, "every watch, slip and shard is placed somewhere (%d of %d)" % [found.x, found.y])
	for person in stage.find_children("*", "Hollow", true, false):
		check(not person.awake, "%s stays as they are: the ward is let go, not woken" % person.name)
	stage.free()


func _open() -> void:
	stage = load("res://scenes/levels/ward3.tscn").instantiate()
	stage.get_node("Stage/Story").free()
	add_child(stage)
	hero = stage.hero
	hero.input = input
	input.axis = 0.0
	await frames(10)
	hero._invulnerable = 9999.0


func title_of(area: SideDistrict) -> String:
	return area.get_node("Stage/Areas").get_child(0).title


## A caption holds two lines. Anything longer would lose its end.
func _captions(area: Node) -> void:
	var long: Array[String] = []
	for node in [area] + area.find_children("*", "", true, false):
		for p in node.get_property_list():
			if p["type"] == TYPE_PACKED_STRING_ARRAY and p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
				for line: String in node.get(p["name"]):
					for version in line.split(" || "):  # one for each hero who might say it
						if not version.begins_with("@") and not StoryCaption.fits(version):
							long.append(version)
	check(long.is_empty(), "every line of talk fits its caption %s" % [long if long else ""])
