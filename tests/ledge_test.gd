extends Node
## Headless test of ledge grabbing for every hero: heroes only grab a ledge
## that is right at their hands, hang with the hands on the ledge's top edge
## (matching the ledge_grab art), and never grab one far above them, one they
## are jumping up past, or one across a gap. Run:
##   godot --headless --path . res://tests/ledge_test.tscn

const HEROES := ["res://data/heroes/renji.tres", "res://data/heroes/sakura.tres", "res://data/heroes/kuro.tres", "res://data/heroes/volt.tres"]

var failures: Array[String] = []
var room: Node
var hero: HeroController
var input := ScriptedInput.new()
var floor_y := 0.0
var start := Vector2.ZERO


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


func _run() -> void:
	room = load("res://scenes/rooms/test_room.tscn").instantiate()
	add_child(room)
	hero = room.get_node("Hero")
	hero.input = input
	for t in room.get_tree().get_nodes_in_group(&"enemy"):
		t.process_mode = Node.PROCESS_MODE_DISABLED
		t.position.y += 5000.0
	await frames(20)
	floor_y = hero.global_position.y
	start = hero.global_position
	for path in HEROES:
		hero.apply_hero(load(path))
		await _test_hero()
	if failures.is_empty():
		print("LEDGE TEST PASSED")
		get_tree().quit(0)
	else:
		print("LEDGE TEST FAILED: %d" % failures.size())
		get_tree().quit(1)


## Height of the raised hand above the feet in the last ledge_grab frame.
func _hand_height_in_art() -> float:
	var frames_res := hero.sprite.sprite_frames
	var last := frames_res.get_frame_count(&"ledge_grab") - 1
	var used := SpriteSheet.load_sheet(hero.hero.sprite_sheet).used_rect(&"ledge_grab", last)
	# The frame is drawn at sprite.offset (feet anchor at the origin).
	return -(hero.sprite.offset.y + used.position.y)


## Build a wall whose top edge is at top_y, with its near face at wall_x, put
## the hero beside it (gap px away) with feet at feet_y, moving at vy, pushing
## toward the wall. Returns true if the hero grabbed within n frames.
func _try(top_y: float, feet_y: float, vy: float, n: int, gap := 0.0) -> bool:
	var wall := SolidBlock.new()
	wall.size = Vector2(120, floor_y - top_y)
	var wall_x := start.x + 60.0
	wall.position = Vector2(wall_x, top_y)
	room.add_child(wall)
	# Lift the hero into open air first so it is not still "on the floor"
	# from standing when it is placed beside the wall.
	hero.global_position = start + Vector2(0, -200)
	hero.velocity = Vector2.ZERO
	await frames(2)
	hero._enter(HeroController.State.MOVE)
	hero._regrab_block = 0.0
	hero.facing = 1
	hero.global_position = Vector2(wall_x - hero.hero.body_size.x * 0.5 - 0.5 - gap, feet_y)
	hero.velocity = Vector2(0, vy)
	input.axis = 1.0
	var grabbed := false
	for i in n:
		await get_tree().physics_frame
		if hero.state == HeroController.State.LEDGE:
			grabbed = true
			break
	input.axis = 0.0
	wall.queue_free()
	return grabbed


func _test_hero() -> void:
	var h := hero.hero
	var reach := h.get_ledge_reach()
	print("%s ledge test (body %d px, reach %d px)" % [h.display_name, h.body_size.y, reach])

	var art := _hand_height_in_art()
	check(art >= reach and art - reach <= 8.0,
		"ledge_reach matches the hand in the ledge_grab art (art %.0f px, reach %.0f px)" % [art, reach])

	# Falling against a wall whose top is just below the hands: grab, and hang
	# with the hands on the edge.
	var top := floor_y - 120.0
	var grabbed := await _try(top, top + reach - 10.0, 60.0, 30)
	check(grabbed, "falling past a ledge at hand height grabs it")
	if grabbed:
		var hands := hero.global_position.y - reach
		check(absf(hands - top) <= 1.0, "hangs with the hands on the ledge top (off by %.1f px)" % (hands - top))
	await _reset()

	# A ledge well above the hands (still above the body) is out of reach.
	grabbed = await _try(top, top + reach + 40.0, 0.0, 10)
	check(not grabbed, "a ledge 40 px above the hands is not grabbed")
	await _reset()

	# A ledge just above the head but under the old window is not grabbed
	# either: the hands, not the head, decide.
	if reach - h.body_size.y > 14.0:
		grabbed = await _try(top, top + h.body_size.y + 8.0, 0.0, 3)
		check(not grabbed, "a ledge just above the head but below the hands is not grabbed early")
		await _reset()

	# Jumping up past a ledge never grabs it.
	grabbed = await _try(top, top + reach - 2.0, -300.0, 4)
	check(not grabbed, "rising past a ledge does not grab it")
	await _reset()

	# A wall across a gap is out of reach sideways.
	grabbed = await _try(top, top + reach - 2.0, 60.0, 2, 10.0)
	check(not grabbed, "a ledge 10 px away sideways is not grabbed")
	await _reset()

	# Grabbing with a small gap snaps flush to the wall edge and climbs smoothly onto the top.
	await _test_climb(top)
	await _reset()


func _test_climb(top_y: float) -> void:
	var h := hero.hero
	var reach := h.get_ledge_reach()
	var wall := SolidBlock.new()
	wall.size = Vector2(120, floor_y - top_y)
	var wall_x := start.x + 60.0
	wall.position = Vector2(wall_x, top_y)
	room.add_child(wall)
	hero.global_position = start + Vector2(0, -200)
	hero.velocity = Vector2.ZERO
	await frames(2)
	hero._enter(HeroController.State.MOVE)
	hero._regrab_block = 0.0
	hero.facing = 1
	hero.global_position = Vector2(wall_x - h.body_size.x * 0.5 - 1.5, top_y + reach - 2.0)
	hero.velocity = Vector2(0, 60.0)
	input.axis = 1.0
	var grabbed := false
	for i in 15:
		await get_tree().physics_frame
		if hero.state == HeroController.State.LEDGE:
			grabbed = true
			break
	input.axis = 0.0
	var want_x := wall_x - h.body_size.x * 0.5
	check(grabbed and absf(hero.global_position.x - want_x) <= 0.5,
		"grabbing snaps flush to the wall edge (x=%.1f, want %.1f)" % [hero.global_position.x, want_x])
	var hang_y := hero.global_position.y
	input.tap(&"jump")
	var mid_rose := false
	for i in 16:
		await get_tree().physics_frame
		if hero.state == HeroController.State.CLIMB and hero.global_position.y < hang_y - 20.0:
			mid_rose = true
			break
	check(mid_rose, "climbing lifts the hero smoothly during climb_up")
	await frames(30)
	check(hero.state == HeroController.State.MOVE and hero.global_position.y <= top_y and hero.global_position.x > wall_x,
		"climbing finishes standing on the ledge (pos=%.1f, %.1f)" % [hero.global_position.x, hero.global_position.y])
	wall.queue_free()


func _reset() -> void:
	input.axis = 0.0
	input.held.clear()
	hero._enter(HeroController.State.MOVE)
	hero.global_position = start
	hero.velocity = Vector2.ZERO
	await frames(40)
