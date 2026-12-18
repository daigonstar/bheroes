extends Node
## Headless test for the Cinder Ward blockout: the 3D set and the colliders
## are placed in the scene and match layout.json, every jump on the main route and the rooftop
## route can be made, and reaching the relay clears the mission.
## Run:  godot --headless --path . res://tests/cinder_ward_test.tscn

var failures: Array[String] = []
var level: CinderWardLevel
var hero: HeroController
var input := ScriptedInput.new()


func _ready() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


## Stand on start, jump holding dir, and check the hero lands at height land_y.
func jump_to(start: Vector2, dir: float, land_y: float, what: String) -> void:
	hero.global_position = start
	hero.velocity = Vector2.ZERO
	await frames(6)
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


## Compares two layouts, ignoring the comment line.
func _same_layout(a: Dictionary, b: Dictionary) -> bool:
	a = a.duplicate()
	b = b.duplicate()
	a.erase("comment")
	b.erase("comment")
	return JSON.stringify(a) == JSON.stringify(b)


func _run() -> void:
	level = load("res://scenes/levels/cinder_ward.tscn").instantiate()
	add_child(level)
	hero = level.hero
	hero.input = input
	await frames(10)
	print("Cinder Ward blockout test")

	var solids: Array = level.layout["solids"]
	check(solids.size() >= 30 and level.get_node("Level").get_child_count() == solids.size(), "%d level blocks placed in the scene" % solids.size())
	var on_disk = JSON.parse_string(FileAccess.get_file_as_string(level.layout_path))
	var from_scene = JSON.parse_string(JSON.stringify(level.layout))
	check(on_disk is Dictionary and _same_layout(on_disk, from_scene), "layout.json matches the scene (if not: open and save the scene, or run tools/godot/write_stage_layout.tscn)")
	var meshes := level.find_children("*", "MeshInstance3D", true, false).size()
	var lamps := level.find_children("*", "OmniLight3D", true, false).size()
	check(meshes >= 20, "loads the 3D set (%d meshes)" % meshes)
	check(lamps >= 20, "turns set markers into lights (%d)" % lamps)
	check(level.camera_3d.current, "3D camera is live behind the 2D layer")
	check(hero.is_on_floor() and absf(hero.global_position.y) < 1.0, "hero starts on the street")
	check(level.enemies_total == 14, "14 enemies placed (%d)" % level.enemies_total)
	check(get_tree().get_nodes_in_group(&"hollow").size() == 5, "5 Hollows stand in the ward")

	# Take the enemies out so the route checks only test the level's shapes,
	# and skip the boss: its van becomes the wreck in the tunnel.
	level.get_node("Enemies").queue_free()
	level.boss.mark_beaten()
	await frames(2)

	# Rooftop route over Noodle Street to Stormfang.
	await jump_to(Vector2(545, -60), 1.0, -112, "awning to the air conditioner")
	await jump_to(Vector2(630, -112), 1.0, -140, "air conditioner to the fire escape")
	await jump_to(Vector2(800, -140), 0.0, -200, "fire escape up a floor")
	await jump_to(Vector2(880, -200), 1.0, -258, "fire escape to the skybridge")

	# Transformer yard gantry to the Ward Coat.
	await jump_to(Vector2(2190, -48), 1.0, -100, "transformer to the pipe bridge")
	await jump_to(Vector2(2320, -100), 1.0, -150, "pipe bridge to the gantry")

	# Down the steps into the tunnel.
	hero.global_position = Vector2(3300, 0)
	await frames(4)
	input.axis = 1.0
	await frames(110)
	input.axis = 0.0
	await frames(30)
	check(hero.is_on_floor() and absf(hero.global_position.y - 150) < 2.0 and hero.global_position.x > 3560,
		"walks down the steps to the tunnel floor")
	await jump_to(Vector2(4440, 150), 1.0, 90, "tunnel floor onto the van wreck")

	# Up the service shaft.
	await jump_to(Vector2(5260, 150), 0.0, 95, "shaft: floor to catwalk 1")
	await jump_to(Vector2(5310, 95), 1.0, 40, "shaft: catwalk 1 to 2")
	await jump_to(Vector2(5370, 40), -1.0, -15, "shaft: catwalk 2 to 3")
	await jump_to(Vector2(5310, -15), 1.0, -70, "shaft: catwalk 3 to 4")
	await jump_to(Vector2(5370, -70), -1.0, -125, "shaft: catwalk 4 to 5")
	await jump_to(Vector2(5310, -125), 1.0, -180, "shaft: catwalk 5 to 6")
	await jump_to(Vector2(5420, -180), 1.0, -235, "shaft: catwalk 6 to the exit rooftop")

	# The relay clears the mission.
	check(not level.mission_cleared, "mission not cleared before the relay")
	hero.global_position = Vector2(6000, -235)
	input.axis = 1.0
	await frames(70)
	input.axis = 0.0
	await frames(5)
	check(level.mission_cleared and level.clear_panel.visible, "reaching the relay clears the mission")

	print("%d failure(s)" % failures.size())
	get_tree().quit(1 if failures.size() > 0 else 0)
