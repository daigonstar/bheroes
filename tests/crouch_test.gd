extends Node
## Headless test of crouching for every hero: holding down ducks and letting go
## stands up, running wins over a stick held a little low, shots at standing
## height pass over, and any other action starts from a crouch. Run:
##   godot --headless --path . --fixed-fps 60 res://tests/crouch_test.tscn
## Without --headless, "-- out_dir" at the end saves a picture of each crouch.

const HEROES := ["renji", "sakura", "kuro", "volt"]


## A stick that can be part way down.
class Stick extends ScriptedInput:
	var down := 0.0

	func down_strength() -> float:
		return down


var failures: Array[String] = []
var room: Node
var hero: HeroController
var input := Stick.new()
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


func settle() -> void:
	input.axis = 0.0
	input.down = 0.0
	input.held.clear()
	await frames(70)
	hero.global_position = start
	hero.velocity = Vector2.ZERO
	hero.facing = 1
	hero._invulnerable = 0.0
	await frames(4)


func _run() -> void:
	room = load("res://scenes/rooms/test_room.tscn").instantiate()
	add_child(room)
	hero = room.get_node("Hero")
	hero.input = input
	for t in room.get_tree().get_nodes_in_group(&"enemy"):
		t.process_mode = Node.PROCESS_MODE_DISABLED
		t.position.y += 5000.0
	await frames(20)
	start = hero.global_position
	for id: String in HEROES:
		hero.apply_hero(load("res://data/heroes/%s.tres" % id))
		print("%s crouch test" % hero.hero.display_name)
		await _test_hero(id)
	Sfx.stop_all()
	await frames(5)
	if failures.is_empty():
		print("CROUCH TEST PASSED")
		get_tree().quit(0)
	else:
		print("CROUCH TEST FAILED: %d" % failures.size())
		get_tree().quit(1)


func _test_hero(id: String) -> void:
	await settle()
	input.down = 1.0
	await frames(12)
	var frames_res := hero.sprite.sprite_frames
	check(hero.is_crouching() and hero.sprite.animation == &"crouch", "holding down crouches")
	check(hero.sprite.frame == frames_res.get_frame_count(&"crouch") - 1, "holds the lowest pose")
	await _picture(id)
	input.axis = -1.0
	await frames(6)
	check(hero.is_crouching() and hero.facing == -1 and absf(hero.global_position.x - start.x) < 2.0, "turns round without moving")
	input.axis = 0.0
	input.down = 0.0
	await frames(10)
	check(not hero.is_crouching() and hero.sprite.animation == &"idle", "letting go stands up")

	# Sticks: running with the stick a little low keeps running.
	await settle()
	input.axis = 0.85
	input.down = 0.5
	await frames(12)
	check(not hero.is_crouching() and hero.velocity.x > 80.0, "a stick held a little low still runs")
	input.axis = 0.3
	input.down = 0.95
	await frames(20)
	check(hero.is_crouching() and absf(hero.velocity.x) < 1.0, "pulling it down stops and crouches")

	# What goes over and what doesn't.
	check(await _shot_hits("trooper", &"_burst", false), "a trooper's shots hit a standing hero")
	check(not await _shot_hits("trooper", &"_burst", true), "a trooper's shots pass over a crouch")
	check(await _shot_hits("choir_zealot", &"_pulse", false), "a zealot's pulse hits a standing hero")
	check(not await _shot_hits("choir_zealot", &"_pulse", true), "a zealot's pulse passes over a crouch")
	check(await _drone_hits(false), "a drone's shot hits a standing hero")
	check(not await _drone_hits(true), "a drone's shot passes over a crouch")
	check(await _beam_hits(48.0, false), "a beam at chest height hits a standing hero")
	check(not await _beam_hits(48.0, true), "a beam at chest height passes over a crouch")
	check(await _beam_hits(12.0, true), "a beam along the floor hits a crouch")
	await settle()
	input.down = 1.0
	await frames(6)
	var hp := hero.hp
	Bolt.fire(room, start + Vector2(120, -100), Vector2(-120, 72).normalized() * 200.0, {"damage": 1})
	await frames(70)
	check(hero.hp < hp, "a shot aimed at the hero still hits a crouch")

	# Everything else starts from a crouch and stands the hero up.
	for action: StringName in [&"attack_light", &"attack_heavy", &"dodge", &"dash", &"jump"]:
		await settle()
		input.down = 1.0
		await frames(8)
		input.press(action)
		await frames(3)
		var tall := (hero.hurt_shape.shape as RectangleShape2D).size.y > hero.hero.crouch_height
		var began := not hero.is_on_floor() if action == &"jump" else hero.state != HeroController.State.MOVE
		check(began and not hero.is_crouching() and tall, "%s works from a crouch" % action)


## Fires a level beam this far above the floor; true if it did damage.
func _beam_hits(height: float, crouch: bool) -> bool:
	await settle()
	input.down = 1.0 if crouch else 0.0
	await frames(12)
	var hp := hero.hp
	RailBeam.fire(room, start + Vector2(-40, -height), Vector2.RIGHT, 80.0, null, 1)
	return hero.hp < hp


## Has a real drone fire from where it hovers, at the top and bottom of its
## bob and from a little closer in; true if any shot did damage.
func _drone_hits(crouch: bool) -> bool:
	var hits := 0
	for away: float in [110.0, 90.0]:
		for bob: float in [-6.0, 6.0]:
			await settle()
			input.down = 1.0 if crouch else 0.0
			var drone: CombatDrone = load("res://scenes/enemies/combat_drone.tscn").instantiate()
			drone.position = start + Vector2(away, -drone.hover_height + bob)
			room.add_child(drone)
			await frames(8)
			hero.hp = Party.get_hp(hero.hero.id)
			var hp := hero.hp
			drone.facing = -1
			drone.start_move(drone._shot)
			for i in 120:
				await get_tree().physics_frame
				drone._cooldown = 9.0
				if hero.hp < hp:
					hits += 1
					break
			drone.queue_free()
			get_tree().call_group(Bolt.GROUP, &"queue_free")
			Party.restore_hp()
	check(hits in [0, 4], "...the same every time (%d of 4)" % hits)
	return hits > 0


## Has a real enemy fire its move at the hero; true if it did damage.
func _shot_hits(enemy_id: String, move: StringName, crouch: bool) -> bool:
	await settle()
	input.down = 1.0 if crouch else 0.0
	var enemy: Enemy = load("res://scenes/enemies/%s.tscn" % enemy_id).instantiate()
	enemy.position = start + Vector2(150, 0)
	room.add_child(enemy)
	await frames(4)
	hero.hp = Party.get_hp(hero.hero.id)
	var hp := hero.hp
	enemy.facing = -1
	enemy.start_move(enemy.get(move))
	var hit := false
	for i in 150:
		await get_tree().physics_frame
		enemy._cooldown = 9.0
		enemy.global_position.x = start.x + 150.0  # far enough that only the shot can reach
		hit = hit or hero.hp < hp
	enemy.queue_free()
	Party.restore_hp()
	return hit


func _picture(id: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args[0].path_join("crouch_%s.png" % id))
