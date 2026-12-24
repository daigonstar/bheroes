extends Node
## Headless TDD test for the extended Cinder Ward stage mechanics and gear:
##   - New equipment resources (Gale Edge, Runner's Visor, Surge Coil)
##   - FlameGate: blocks walking and ordinary attacks, shatters on Flame Dash
##   - Petal Jump high route: 115 px loft rejects single jump, clears with Sakura
##   - ArcHazard: dormant -> warning -> unblockable electrical shock cycle
##   - PitZone: rooftop chasm fall damage, safe-ledge rescue, and lethal fall
##   - AmbushArena: trigger lock-in, camera clamp, wave clear unlock, death reset
## Run:  godot --headless --path . res://tests/stage_mechanics_test.tscn

const HERO_SCENE := preload("res://scenes/heroes/hero.tscn")
const TROOPER_SCENE := preload("res://scenes/enemies/trooper.tscn")

var failures: Array[String] = []
var world: Node2D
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


func _fresh_arena() -> void:
	if is_instance_valid(world):
		world.queue_free()
		await frames(2)
	Party.reset()
	Engine.time_scale = 1.0
	world = Node2D.new()
	add_child(world)
	var floor_block := SolidBlock.new()
	floor_block.position = Vector2(-200, 0)
	floor_block.size = Vector2(1680, 80)
	floor_block.kind = "street"
	world.add_child(floor_block)
	hero = HERO_SCENE.instantiate() as HeroController
	hero.position = Vector2(100, 0)
	world.add_child(hero)
	hero.input = input
	await frames(6)


func _run() -> void:
	print("Stage mechanics & extended gear test")
	await _test_new_gear()
	await _test_flame_gate()
	await _test_petal_jump_loft()
	await _test_arc_hazard()
	await _test_pit_zone()
	await _test_ambush_arena()
	await _test_stage_layout_export()

	if is_instance_valid(world):
		world.free()
	print("%d failure(s)" % failures.size())
	Engine.time_scale = 1.0
	get_tree().quit(1 if failures.size() > 0 else 0)


func _test_new_gear() -> void:
	Party.reset()
	var gale := Party.get_item(&"gale_katana")
	var visor := Party.get_item(&"runner_visor")
	var coil := Party.get_item(&"surge_coil")
	check(gale != null and gale.hero_id == &"sakura" and gale.attack == 4, "Gale Edge loads as Sakura's weapon upgrade")
	check(visor != null and visor.slot == EquipmentData.Slot.HEAD and visor.defense == 2, "Runner's Visor loads into the HEAD slot")
	check(coil != null and coil.slot == EquipmentData.Slot.ACCESSORY and coil.attack == 2, "Surge Coil loads into the ACCESSORY slot")
	Party.give(&"gale_katana")
	Party.give(&"runner_visor")
	Party.give(&"surge_coil")
	check(Party.equip(&"sakura", &"weapon", &"gale_katana"), "Sakura equips Gale Edge")
	check(Party.equip(&"sakura", &"head", &"runner_visor"), "crew equips Runner's Visor")
	check(Party.equip(&"sakura", &"acc1", &"surge_coil"), "crew equips Surge Coil")
	var st := Party.stats_for(&"sakura")
	check(st.attack >= 6 and st.defense >= 2 and st.speed_mult > 1.1, "equipped stats combine attack, defence and speed")


func _test_flame_gate() -> void:
	await _fresh_arena()
	var gate_script := load("res://scripts/world/stage/flame_gate.gd") as Script
	check(gate_script != null, "FlameGate script exists")
	if gate_script == null:
		return
	var gate: Node2D = gate_script.new()
	gate.position = Vector2(220, -84)
	gate.set("size", Vector2(20, 84))
	world.add_child(gate)
	var opened_count := [0]
	gate.connect("opened", func() -> void: opened_count[0] += 1)
	await frames(4)

	# Walking into a closed gate stops the hero.
	hero.global_position = Vector2(180, 0)
	input.axis = 1.0
	await frames(35)
	input.axis = 0.0
	await frames(4)
	check(not gate.get("broken") and hero.global_position.x < 220.0, "closed FlameGate blocks walking")

	# Light and heavy slashes bounce off without breaking it.
	hero.facing = 1
	input.tap(&"attack_light")
	await frames(25)
	check(not gate.get("broken"), "light attack does not break FlameGate")
	input.tap(&"attack_heavy")
	await frames(40)
	check(not gate.get("broken"), "heavy attack does not break FlameGate (requires thermal dash)")

	# Sakura's Wave also bounces off.
	Party.cycle_lead()
	await frames(30)
	hero.global_position = Vector2(170, 0)
	hero.facing = 1
	await frames(4)
	input.tap(&"dash")
	await frames(35)
	check(not gate.get("broken"), "Sakura Wave does not melt FlameGate")

	# Switch back to Renji and Flame Dash right through the barrier.
	Party.cycle_lead()
	await frames(30)
	hero.global_position = Vector2(175, 0)
	hero.facing = 1
	await frames(4)
	input.tap(&"dash")
	await frames(30)
	check(gate.get("broken") and opened_count[0] == 1, "Renji's Flame Dash shatters FlameGate and emits opened")
	check(hero.global_position.x > 240.0, "Renji dashes cleanly through the shattered gate (x=%.0f)" % hero.global_position.x)

	gate.call("reset_gate")
	await frames(2)
	check(not gate.get("broken"), "reset_gate() restores the barrier")


func _test_petal_jump_loft() -> void:
	await _fresh_arena()
	var loft := SolidBlock.new()
	loft.position = Vector2(200, -116)
	loft.size = Vector2(140, 8)
	loft.one_way = true
	loft.kind = "catwalk"
	world.add_child(loft)
	await frames(4)

	# Renji's single jump cannot reach a 116 px one-way loft.
	hero.global_position = Vector2(240, 0)
	input.press(&"jump")
	var renji_min_y := 0.0
	for i in 70:
		await get_tree().physics_frame
		renji_min_y = minf(renji_min_y, hero.global_position.y)
	input.release(&"jump")
	await frames(10)
	check(absf(hero.global_position.y) < 2.0 and renji_min_y > -110.0,
		"116 px one-way loft is above Renji's single jump (peak %.0f)" % renji_min_y)

	# Sakura's Jump + Petal Jump reaches the loft cleanly.
	Party.cycle_lead()
	await frames(30)
	hero.global_position = Vector2(240, 0)
	hero.velocity = Vector2.ZERO
	await frames(4)
	input.press(&"jump")
	await frames(18)
	input.release(&"jump")
	await frames(2)
	input.press(&"jump")
	var landed := false
	for i in 80:
		await get_tree().physics_frame
		if i > 6 and hero.is_on_floor() and absf(hero.global_position.y - (-116.0)) < 2.0:
			landed = true
			break
	input.release(&"jump")
	check(landed, "Sakura's Petal Jump lands on the 116 px loft (y=%.0f)" % hero.global_position.y)


func _test_arc_hazard() -> void:
	await _fresh_arena()
	var arc_script := load("res://scripts/world/stage/arc_hazard.gd") as Script
	check(arc_script != null, "ArcHazard script exists")
	if arc_script == null:
		return
	var arc: Node2D = arc_script.new()
	arc.position = Vector2(260, 0)
	arc.set("width", 100.0)
	arc.set("height", 28.0)
	arc.set("idle_time", 2.0)
	arc.set("warn_time", 0.6)
	arc.set("active_time", 1.0)
	arc.set("damage", 15)
	world.add_child(arc)
	await frames(2)

	hero.global_position = Vector2(300, 0)
	var hp_before := hero.hp
	arc.call("set_cycle_time", 0.2)
	await frames(6)
	check(not arc.call("is_warning") and not arc.call("is_active") and hero.hp == hp_before,
		"dormant ArcHazard deals no damage")

	arc.call("set_cycle_time", 2.1)
	await frames(4)
	check(arc.call("is_warning") and not arc.call("is_active") and hero.hp == hp_before,
		"telegraphing ArcHazard warns without damaging")

	# Guarding does not block floor electrical arcs.
	input.press(&"guard")
	await frames(3)
	arc.call("set_cycle_time", 2.7)
	await frames(6)
	input.release(&"guard")
	check(arc.call("is_active") and hero.hp < hp_before,
		"active ArcHazard shocks the hero through guard (HP %d -> %d)" % [hp_before, hero.hp])


func _test_pit_zone() -> void:
	await _fresh_arena()
	var pit_script := load("res://scripts/world/stage/pit_zone.gd") as Script
	check(pit_script != null, "PitZone script exists")
	if pit_script == null:
		return
	var pit: Area2D = pit_script.new()
	pit.position = Vector2(1500, 40)
	pit.set("size", Vector2(240, 140))
	pit.set("fall_damage", 20)
	pit.set("fallback_spawn", Vector2(1440, 0))
	world.add_child(pit)
	await frames(4)

	# Even while invulnerable, falling into a pit rescues the hero to safety and applies fall damage.
	var hp_before := hero.hp
	hero._invulnerable = 0.8
	hero.global_position = Vector2(1580, 70)
	await frames(8)
	check(hero.hp == hp_before - 20, "PitZone deals fall_damage (%d -> %d)" % [hp_before, hero.hp])
	check(hero.global_position.distance_to(Vector2(1440, 0)) < 16.0 and hero.global_position.y <= 2.0,
		"PitZone rescues surviving hero back to safe ledge (at %.0f, %.0f)" % [hero.global_position.x, hero.global_position.y])

	# Lethal fall when the last hero has 1 HP triggers death and pulls the body out of the pit.
	Party.set_hp(&"sakura", 0)
	Party.set_hp(&"renji", 5)
	hero.hp = 5
	var died_count := [0]
	hero.died.connect(func() -> void: died_count[0] += 1)
	hero.global_position = Vector2(1580, 70)
	await frames(8)
	check(hero.hp == 0 and died_count[0] == 1, "lethal pit fall with no living backup triggers hero.died")
	check(hero.global_position.y <= 4.0, "fallen hero is placed on the ledge rather than falling forever")


func _test_ambush_arena() -> void:
	await _fresh_arena()
	var ambush_script := load("res://scripts/world/stage/ambush_arena.gd") as Script
	check(ambush_script != null, "AmbushArena script exists")
	if ambush_script == null:
		return
	var cam := GameCamera.new()
	cam.limit_left = 0
	cam.limit_right = 5000
	world.add_child(cam)
	var trooper := TROOPER_SCENE.instantiate() as Trooper
	trooper.position = Vector2(760, 0)
	trooper.respawn_time = -1.0
	world.add_child(trooper)

	var ambush: Node2D = ambush_script.new()
	ambush.position = Vector2(500, 0)
	ambush.set("width", 400.0)
	ambush.set("trigger_offset", 120.0)
	world.add_child(ambush)
	ambush.call("setup", hero, cam, [trooper])
	await frames(4)

	check(not ambush.call("is_locked") and not ambush.call("is_cleared"), "AmbushArena starts unlocked")
	hero.global_position = Vector2(640, 0)
	await frames(4)
	check(ambush.call("is_locked") and cam.limit_left >= 480 and cam.limit_right <= 920,
		"crossing trigger locks AmbushArena walls and clamps camera")

	# Hero cannot walk out past the left barrier while locked.
	hero.global_position = Vector2(530, 0)
	input.axis = -1.0
	await frames(30)
	input.axis = 0.0
	check(hero.global_position.x >= 500.0, "left barrier keeps hero inside the ambush (x=%.0f)" % hero.global_position.x)

	# Defeating the ambush enemies unlocks the walls and restores camera bounds.
	var lethal := HitInfo.new()
	lethal.damage = 999
	lethal.breaks_aegis = true
	trooper.take_hit(lethal)
	await frames(6)
	check(ambush.call("is_cleared") and not ambush.call("is_locked"), "defeating all ambush enemies clears and opens the arena")
	check(cam.limit_left == 0 and cam.limit_right == 5000, "camera limits restore on ambush clear")

	# Dying mid-ambush unlocks the arena so a respawned hero can re-enter.
	var trooper2 := TROOPER_SCENE.instantiate() as Trooper
	trooper2.position = Vector2(1150, 0)
	trooper2.respawn_time = -1.0
	world.add_child(trooper2)
	var ambush2: Node2D = ambush_script.new()
	ambush2.position = Vector2(950, 0)
	ambush2.set("width", 320.0)
	ambush2.set("trigger_offset", 80.0)
	world.add_child(ambush2)
	ambush2.call("setup", hero, cam, [trooper2])
	hero.global_position = Vector2(1060, 0)
	await frames(4)
	check(ambush2.call("is_locked"), "second AmbushArena locks on entry")
	hero.died.emit()
	await frames(2)
	check(not ambush2.call("is_locked") and not ambush2.call("is_cleared") and cam.limit_right == 5000,
		"party wipe mid-ambush unlocks barriers and restores camera without marking cleared")

	# An enemy lured out of the arena is brought back in, so it can still open.
	var stray: Trooper = load("res://scenes/enemies/trooper.tscn").instantiate()
	stray.position = Vector2(1500, 0)
	stray.respawn_time = -1.0
	world.add_child(stray)
	var ambush3: Node2D = ambush_script.new()
	ambush3.position = Vector2(1450, 0)
	ambush3.set("width", 320.0)
	ambush3.set("trigger_offset", 80.0)
	world.add_child(ambush3)
	ambush3.call("setup", hero, cam, [stray])
	stray.global_position = Vector2(1300, 0)
	hero.respawn(Vector2(1600, 0))
	await frames(4)
	check(ambush3.call("is_locked") and stray.global_position.x > 1450.0 and stray.global_position.x < 1770.0,
		"an enemy lured outside is locked in with the hero (x=%.0f)" % stray.global_position.x)


func _test_stage_layout_export() -> void:
	var root := Node2D.new()
	var stage := Node2D.new()
	stage.name = "Stage"
	root.add_child(stage)
	var gates := Node2D.new()
	gates.name = "Gates"
	stage.add_child(gates)
	var g := FlameGate.new()
	g.name = "AlleyGate"
	g.position = Vector2(3100, -84)
	g.size = Vector2(20, 84)
	gates.add_child(g)
	var hazards := Node2D.new()
	hazards.name = "Hazards"
	stage.add_child(hazards)
	var h := ArcHazard.new()
	h.name = "YardCoil1"
	h.position = Vector2(5200, 0)
	h.width = 96.0
	h.height = 26.0
	hazards.add_child(h)
	var pits := Node2D.new()
	pits.name = "Pits"
	stage.add_child(pits)
	var p := PitZone.new()
	p.name = "RoofGap1"
	p.position = Vector2(15100, -220)
	p.size = Vector2(180, 120)
	pits.add_child(p)
	var ambushes := Node2D.new()
	ambushes.name = "Ambushes"
	stage.add_child(ambushes)
	var a := AmbushArena.new()
	a.name = "AlleyAmbush"
	a.position = Vector2(3800, 0)
	a.width = 520.0
	a.trigger_offset = 120.0
	ambushes.add_child(a)
	add_child(root)
	var data := StageLayout.collect(root, 40.0)
	check(data.has("gates") and (data["gates"] as Array).size() == 1 and data["gates"][0]["id"] == "alley_gate",
		"StageLayout exports FlameGate nodes")
	check(data.has("hazards") and (data["hazards"] as Array).size() == 1 and data["hazards"][0]["w"] == 96,
		"StageLayout exports ArcHazard nodes")
	check(data.has("pits") and (data["pits"] as Array).size() == 1 and data["pits"][0]["w"] == 180,
		"StageLayout exports PitZone nodes")
	check(data.has("ambushes") and (data["ambushes"] as Array).size() == 1 and data["ambushes"][0]["right"] == 4320,
		"StageLayout exports AmbushArena nodes")
	root.free()

