extends Node
## Headless test for the extended Cinder Ward vertical slice: the 440 m 3D set
## and all colliders match layout.json, every jump, rooftop chasm crossing,
## Flame Dash vault and Sakura Petal Jump loft on the route can be cleared with
## real physics inputs, and reaching the Beacon relay clears the mission.
## Run:  godot --headless --path . res://tests/cinder_ward_test.tscn

var failures: Array[String] = []
var level: CinderWardLevel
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


## Wait out a tag-in or a door's "interact" pose.
func can_move() -> void:
	for i in 120:
		if hero.state == HeroController.State.MOVE:
			return
		await get_tree().physics_frame


## Stand on start, jump holding dir, and check the hero lands at height land_y.
func jump_to(start: Vector2, dir: float, land_y: float, what: String) -> void:
	hero.global_position = start
	hero.velocity = Vector2.ZERO
	await frames(6)
	await can_move()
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
	check(landed and absf(y - land_y) < 2.0, "%s (landed at %.0f, %.0f)" % [what, hero.global_position.x, y])


## Switch to Sakura if needed, jump + mid-air Petal Jump, and check landing at land_y.
func petal_jump_to(start: Vector2, dir: float, land_y: float, what: String) -> void:
	if hero.hero.id != &"sakura":
		Party.cycle_lead()
		await frames(30)
	hero.global_position = start
	hero.velocity = Vector2.ZERO
	await frames(6)
	await can_move()
	input.axis = dir
	input.press(&"jump")
	await frames(18)
	input.release(&"jump")
	await frames(2)
	input.press(&"jump")
	var landed := false
	for i in 100:
		await get_tree().physics_frame
		if i > 6 and hero.is_on_floor() and absf(hero.global_position.y - land_y) < 2.0:
			landed = true
			break
	input.axis = 0.0
	input.release(&"jump")
	await frames(2)
	var y := hero.global_position.y
	check(landed and absf(y - land_y) < 2.0, "%s (landed at %.0f, %.0f)" % [what, hero.global_position.x, y])


## Switch back to Renji if needed.
func ensure_renji() -> void:
	if hero.hero.id != &"renji":
		Party.cycle_lead()
		await frames(30)


## Compares two layouts, ignoring the comment line.
func _same_layout(a: Dictionary, b: Dictionary) -> bool:
	a = a.duplicate()
	b = b.duplicate()
	a.erase("comment")
	b.erase("comment")
	return JSON.stringify(a) == JSON.stringify(b)


func _run() -> void:
	Party.reset()
	# These would hold the hero still in the middle of the test.
	Party.mark(&"cinder_tunnel_talk")
	Party.mark(&"cinder_relay_talk")
	level = load("res://scenes/levels/cinder_ward.tscn").instantiate()
	add_child(level)
	hero = level.hero
	hero.input = input
	await frames(10)
	print("Cinder Ward extended vertical slice test")

	var solids: Array = level.layout["solids"]
	check(solids.size() >= 70 and level.get_node("Level").get_child_count() == solids.size(),
		"%d level blocks placed in the scene" % solids.size())
	check(int(level.layout["bounds"]["right"]) >= 17000,
		"stage spans %.0f px (%.0f m)" % [float(level.layout["bounds"]["right"]), float(level.layout["bounds"]["right"]) / 40.0])
	var on_disk = JSON.parse_string(FileAccess.get_file_as_string(level.layout_path))
	var from_scene = JSON.parse_string(JSON.stringify(level.layout))
	check(on_disk is Dictionary and _same_layout(on_disk, from_scene),
		"layout.json matches the scene (if not: open and save the scene, or run tools/godot/write_stage_layout.tscn)")
	var meshes := level.find_children("*", "MeshInstance3D", true, false).size()
	var lamps := level.find_children("*", "OmniLight3D", true, false).size()
	check(meshes >= 400, "loads the extended 3D set (%d meshes)" % meshes)
	check(lamps >= 100, "turns set markers into lights (%d)" % lamps)
	check(level.camera_3d.current, "3D camera is live behind the 2D layer")
	check(hero.is_on_floor() and absf(hero.global_position.y) < 1.0, "hero starts on Noodle Street")
	check(level.enemies_total == 43, "43 enemies placed across 8 stretches (%d)" % level.enemies_total)
	check(level.items_total == 7, "7 pieces of gear counted for mission clear (%d)" % level.items_total)
	check(get_tree().get_nodes_in_group(&"hollow").size() == 14, "14 Hollows stand in the ward, side areas included")
	check((level.layout.get("gates", []) as Array).size() == 2, "2 Flame Dash gates placed")
	check((level.layout.get("hazards", []) as Array).size() == 6, "6 electrical arc hazards placed")
	check((level.layout.get("pits", []) as Array).size() == 2, "2 rooftop chasm pit zones placed")
	check((level.layout.get("ambushes", []) as Array).size() == 2, "2 combat ambush lock-ins placed")
	check((level.layout.get("doors", []) as Array).size() == 23, "23 linked building doors/windows placed")
	check((level.layout.get("lore", []) as Array).size() == 8 and level.lore_total == 21,
		"8 lore entries placed on the main route, 21 with the side areas (%d)" % level.lore_total)

	# Remove enemies, hazards and boss so the route checks purely verify traversal geometry.
	level.get_node("Enemies").queue_free()
	level.get_node("Stage/Hazards").queue_free()
	level.boss.mark_beaten()
	await frames(2)

	# 1. Noodle Street & Market Row: skybridge to Stormfang + Sakura's Market Loft.
	await jump_to(Vector2(545, -60), 1.0, -112, "Noodle Street: awning to AC unit")
	await jump_to(Vector2(630, -112), 1.0, -140, "Noodle Street: AC unit to fire escape 1")
	await jump_to(Vector2(800, -140), 0.0, -200, "Noodle Street: fire escape 1 to 2")
	await jump_to(Vector2(880, -200), 1.0, -258, "Noodle Street: fire escape 2 to skybridge")
	await petal_jump_to(Vector2(1300, -258), 0.0, -372, "Market Row: Sakura Petal Jump onto market loft")
	await ensure_renji()
	await jump_to(Vector2(1955, -36), 1.0, -92, "Market Row: crate to balcony 1")
	await jump_to(Vector2(2155, -92), 1.0, -146, "Market Row: balcony 1 to balcony 2")

	# 2. Cinder Back-Alleys: Renji Flame Dash vault (Runner's Visor) + roof climb.
	var alley_gate := level.get_node("Stage/Gates/AlleyGate") as FlameGate
	hero.global_position = Vector2(3115, 0)
	hero.facing = 1
	await frames(4)
	input.tap(&"dash")
	await frames(30)
	check(alley_gate.broken and hero.global_position.x > 3180.0,
		"Back-Alleys: Renji Flame Dashes through AlleyGate into the courier stash")
	await jump_to(Vector2(3050, -40), 1.0, -88, "Back-Alleys: crate to alley awning")
	await jump_to(Vector2(3155, -88), 1.0, -132, "Back-Alleys: awning onto stash roof")

	# 3. Sector 4: Transformer Yard catwalk over arc coil + gantry to Ward Coat.
	await jump_to(Vector2(4995, -56), 1.0, -104, "Transformer Yard: transformer 1 to arc bypass catwalk")
	await jump_to(Vector2(5530, -48), 1.0, -100, "Transformer Yard: transformer 2 to pipe bridge")
	await jump_to(Vector2(5680, -100), 1.0, -152, "Transformer Yard: pipe bridge to gantry")

	# 4. Substation Core: catwalk chain over twin coils + Sakura Petal Jump to Gale Edge.
	await jump_to(Vector2(7605, -52), 1.0, -104, "Substation Core: transformer to coil walk 1")
	await jump_to(Vector2(7775, -104), 1.0, -104, "Substation Core: coil walk 1 to coil walk 2")
	await jump_to(Vector2(7965, -104), 1.0, -156, "Substation Core: coil walk 2 to core deck")
	await petal_jump_to(Vector2(8140, -156), 0.0, -272, "Substation Core: Sakura Petal Jump to control loft (Gale Edge)")
	await ensure_renji()

	# 5. Transit Tunnel & Abandoned Platform: steps down, rail catwalk, Flame Dash rectifier stash.
	hero.global_position = Vector2(9380, 0)
	await frames(4)
	input.axis = 1.0
	await frames(115)
	input.axis = 0.0
	await frames(30)
	check(hero.is_on_floor() and absf(hero.global_position.y - 150) < 2.0 and hero.global_position.x > 9640,
		"Transit Tunnel: walks down the steps onto the concourse floor")
	await jump_to(Vector2(10200, 150), 1.0, 92, "Abandoned Platform: floor onto rail catwalk 1")
	var tunnel_gate := level.get_node("Stage/Gates/TunnelGate") as FlameGate
	hero.global_position = Vector2(10975, 150)
	hero.facing = 1
	await frames(4)
	input.tap(&"dash")
	await frames(30)
	check(tunnel_gate.broken and hero.global_position.x > 11040.0,
		"Abandoned Platform: Renji Flame Dashes into rectifier room (Surge Coil)")

	# 6. Boss Arena: the van's wreck is background, so the way past it is flat.
	hero.global_position = Vector2(12760, 150)
	hero.velocity = Vector2.ZERO
	await frames(10)
	input.axis = 1.0
	await frames(180)
	input.axis = 0.0
	check(hero.global_position.x > 13010.0 and absf(hero.global_position.y - 150.0) < 2.0,
		"Rail Tunnel: walks straight past the van wreck (at %d, %d)" % [hero.global_position.x, hero.global_position.y])

	# 7. Station Exit Stairwell -> Tenement Block (Residential) -> Vertical Tower Ascent Puzzle.
	await jump_to(Vector2(13700, 150), 1.0, 100, "Station Exit: tunnel floor to step 1")
	await jump_to(Vector2(13840, 100), 1.0, 50, "Station Exit: step 1 to step 2")
	await jump_to(Vector2(13980, 50), 1.0, 0, "Station Exit: step 2 onto Residential street")
	await jump_to(Vector2(14500, -40), 1.0, -56, "Tenement Block: dumpster to awning 1")
	await jump_to(Vector2(14690, -56), 1.0, -110, "Tenement Block: awning 1 to balcony 1")
	await jump_to(Vector2(14890, -110), 1.0, -162, "Tenement Block: balcony 1 to balcony 2")
	await jump_to(Vector2(17195, 0), 1.0, -56, "Tower Ascent: shaft floor to tier 1 catwalk")
	await jump_to(Vector2(17355, -56), 1.0, -112, "Tower Ascent: tier 1 to tier 2 balcony")
	await jump_to(Vector2(17425, -112), -1.0, -168, "Tower Ascent: tier 2 switchback to tier 3 awning")
	await jump_to(Vector2(17355, -168), 1.0, -224, "Tower Ascent: tier 3 to tier 4 wall HVAC")
	await jump_to(Vector2(17425, -224), -1.0, -280, "Tower Ascent: tier 4 switchback to 5F mid balcony")
	await jump_to(Vector2(17375, -280), 1.0, -336, "Tower Ascent: 5F mid balcony to tier 6 catwalk")
	await jump_to(Vector2(17425, -336), -1.0, -392, "Tower Ascent: tier 6 switchback to tier 7 balcony")
	await jump_to(Vector2(17355, -392), 1.0, -448, "Tower Ascent: tier 7 to tier 8 catwalk")
	await jump_to(Vector2(17425, -448), -1.0, -504, "Tower Ascent: tier 8 switchback to tier 9 balcony")
	await jump_to(Vector2(17355, -504), 1.0, -552, "Tower Ascent: tier 9 to tier 10 top catwalk")
	await jump_to(Vector2(17555, -552), 1.0, -560, "Tower Ascent: tier 10 onto West Rooftop")

	# 7b. Enterable doors, open-window shortcuts, and Ward Lore discovery.
	var noodle_door := level.get_node("Stage/Doors/NoodleShopDoor") as BuildingDoor
	var noodle_win := level.get_node("Stage/Doors/NoodleIntWindow") as BuildingDoor
	check(noodle_door.travel(hero) and hero.global_position.y == -1450,
		"Door: Noodle Street enters Noodle Shop Upstairs interior")
	check(noodle_win.travel(hero) and absf(hero.global_position.y - (-200)) < 2.0,
		"Window: Noodle Shop 2F window exits onto Fire Escape 2")
	var ticket_door := level.get_node("Stage/Doors/TicketDoor") as BuildingDoor
	var ticket_win := level.get_node("Stage/Doors/TicketIntWindow") as BuildingDoor
	check(ticket_door.travel(hero) and hero.global_position.y == -1450,
		"Door: Terminal platform enters Ticket Office interior")
	check(ticket_win.travel(hero) and absf(hero.global_position.x - 10780) < 2.0,
		"Window: Ticket Office vent window exits onto Rail Catwalk 2")
	var tower_door := level.get_node("Stage/Doors/TowerLobbyDoor") as BuildingDoor
	var tower_win := level.get_node("Stage/Doors/Apt3BIntWindow") as BuildingDoor
	check(tower_door.travel(hero) and hero.global_position.y == -1450,
		"Door: Residential street enters Tower Apt 3B stairwell")
	check(tower_win.travel(hero) and absf(hero.global_position.y - (-280)) < 2.0,
		"Window: Apt 3B window exits onto 5F mid-tower landing")
	for lore_node in level.get_node("Stage/Lore").get_children():
		(lore_node as LorePickup).interact()
	check(Party.lore_found.size() == 8,
		"Lore: all 8 Cinder Ward lore entries collected (%d/8)" % Party.lore_found.size())

	# Falling while indoors: back outside at the checkpoint, with the street camera.
	await can_move()
	noodle_door.travel(hero)
	await frames(2)
	for h in Party.roster:
		Party.set_hp(h.id, 0)
	hero._enter(HeroController.State.DEAD)
	hero.died.emit()
	await frames(120)
	check(not level._inside_building and hero.global_position.y > -1000.0
		and level.camera.limit_right == int(level.layout["bounds"]["right"]),
		"falling indoors returns to the checkpoint outside with the normal camera")

	# 8. Rooftop Crossing: Chasm 1 bridge, Penthouse Petal Jump, Chasm 2 bridge, Beacon Relay.
	await jump_to(Vector2(18230, -560), 1.0, -575, "Rooftop Chasm 1: West Roof onto bridge catwalk 1")
	await jump_to(Vector2(18385, -575), 1.0, -575, "Rooftop Chasm 1: bridge catwalk 1 to bridge catwalk 2")
	await jump_to(Vector2(18515, -575), 1.0, -560, "Rooftop Chasm 1: bridge catwalk 2 onto Mid Roof")
	await jump_to(Vector2(18840, -560), 1.0, -612, "Mid Roof: roof onto penthouse HVAC housing")
	await petal_jump_to(Vector2(18930, -612), 0.0, -726, "Mid Roof: Sakura Petal Jump onto dish walk")
	await ensure_renji()
	await jump_to(Vector2(19290, -560), 1.0, -550, "Rooftop Chasm 2: Mid Roof onto girder catwalk 3")
	await jump_to(Vector2(19500, -550), 1.0, -560, "Rooftop Chasm 2: girder catwalk 3 onto Relay Plaza")

	# Reaching the Beacon Relay clears the mission.
	check(not level.mission_cleared, "mission not cleared before the relay")
	hero.global_position = Vector2(20320, -560)
	input.axis = 1.0
	await frames(70)
	input.axis = 0.0
	await frames(5)
	check(level.mission_cleared and level.clear_panel.visible, "reaching the Beacon relay clears the mission")

	check(ResourceLoader.exists(level.next_stage) and level.next_stage_name in level.clear_label.text, "the clear panel offers the next ward")

	print("%d failure(s)" % failures.size())
	get_tree().quit(1 if failures.size() > 0 else 0)
