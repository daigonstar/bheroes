extends Node
## Headless test of how fighting feels, for every hero: jumps are short and sharp
## but as high and as far as the levels need, a swing leads straight into the next
## thing, and hits freeze, shove, splat and bowl over. Guide:
## docs/dev/combat-feel.md. Run:
##   godot --headless --path . --fixed-fps 60 res://tests/combat_feel_test.tscn

const HEROES: Array[StringName] = [&"renji", &"sakura", &"kuro", &"volt"]
## What the levels were measured for: jump height (px) and how far a running jump
## carries over flat ground (px).
const JUMPS := {&"renji": [69.0, 102.0], &"sakura": [70.9, 136.0], &"kuro": [74.8, 132.0], &"volt": [69.0, 107.0]}
## Longest a full jump may keep anybody in the air, in seconds.
const LONGEST_JUMP := 0.65
const TROOPER := preload("res://scenes/enemies/trooper.tscn")

var failures: Array[String] = []
var room: Node
var hero: HeroController
var input := ScriptedInput.new()
var start := Vector2.ZERO


func _ready() -> void:
	StoryScene.openings = false
	for id in HEROES:
		Party.join(id)
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Wait out a hit-stop, which runs on the wall clock.
func thaw() -> void:
	while GameFeel.is_frozen():
		await get_tree().process_frame


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func reset(at := Vector2.INF) -> void:
	input.axis = 0.0
	input.held.clear()
	await thaw()
	await frames(45)
	hero.global_position = start if at == Vector2.INF else at
	hero.velocity = Vector2.ZERO
	hero.facing = 1
	await frames(6)


func enemy_at(x: float) -> Trooper:
	var t := TROOPER.instantiate() as Trooper
	t.position = Vector2(x, start.y)
	t.aegis_max = 0
	t.sight_range = 0.0
	t.max_hp = 500
	room.add_child(t)
	return t


func _run() -> void:
	room = load("res://scenes/rooms/test_room.tscn").instantiate()
	add_child(room)
	hero = room.get_node("Hero")
	hero.input = input
	hero.follow_party = false
	for t in get_tree().get_nodes_in_group(&"enemy"):
		t.queue_free()
	await frames(20)
	start = Vector2(850.0, hero.global_position.y)  # a long stretch of clear floor
	print("Combat feel test")
	for id in HEROES:
		hero.apply_hero(Party.get_hero(id))
		await reset()
		await _jumps(id)
		await _swings(id)
	hero.apply_hero(Party.get_hero(&"renji"))
	await _hits()
	print("Result: %s" % ("PASS" if failures.is_empty() else "%d FAILED" % failures.size()))
	Sfx.stop_all()
	await frames(5)
	get_tree().quit(0 if failures.is_empty() else 1)


func _jumps(id: StringName) -> void:
	input.axis = 1.0
	await frames(25)
	var from := hero.global_position
	var top := from.y
	input.press(&"jump")
	await frames(2)
	var ticks := 2
	while not hero.is_on_floor() and ticks < 120:
		top = minf(top, hero.global_position.y)
		await get_tree().physics_frame
		ticks += 1
	var far := hero.global_position.x - from.x
	var need: Array = JUMPS[id]
	check(from.y - top >= need[0], "%s jumps %.1f px high (needs %.1f)" % [id, from.y - top, need[0]])
	check(far >= need[1], "%s jumps %.0f px far (needs %.0f)" % [id, far, need[1]])
	check(ticks / 60.0 <= LONGEST_JUMP, "%s is down again after %.2f s" % [id, ticks / 60.0])
	await reset()


func _until_after_swing() -> void:
	for i in 90:
		if hero.current_attack and hero.sprite.frame > hero.current_attack.active_end:
			return
		await get_tree().physics_frame


func _swings(id: StringName) -> void:
	# The follow-through of the slowest swing gives way to a jump, and to running.
	input.tap(&"attack_heavy")
	await frames(2)
	await _until_after_swing()
	input.press(&"jump")
	await frames(3)
	check(not hero.is_on_floor(), "%s can jump out of a finished heavy" % id)
	await reset()
	input.tap(&"attack_heavy")
	await frames(2)
	await _until_after_swing()
	input.axis = 1.0
	var frames_left := hero.sprite.sprite_frames.get_frame_count(&"heavy") - hero.sprite.frame
	await frames(8)
	check(hero.state == HeroController.State.MOVE, "%s can run out of a finished heavy (%d frames were left)" % [id, frames_left])
	# Running on for a beat doesn't lose the place in the combo.
	await reset()
	input.tap(&"attack_light")
	await frames(2)
	while hero.state == HeroController.State.ATTACK:
		await get_tree().physics_frame
	await frames(4)
	input.tap(&"attack_light")
	await frames(2)
	check(hero.current_attack != null and hero.current_attack.id == &"light2", "%s: a slightly late press still gets the second swing" % id)
	await reset()
	# Pressed during the roll, it comes out as the roll ends.
	input.tap(&"dodge")
	await frames(16)
	input.tap(&"attack_light")
	await frames(10)
	check(hero.state == HeroController.State.ATTACK, "%s: an attack pressed at the end of a roll comes out" % id)
	await reset()


func _hits() -> void:
	# An enemy just out of reach: the swing steps in. Nobody there: it doesn't run off.
	await reset()
	var reach := hero.hero.get_move(&"light").hitbox.end.x
	input.tap(&"attack_light")
	await frames(30)
	var plain := hero.global_position.x - start.x
	await reset()
	var enemy := enemy_at(start.x + reach + 30.0)
	await frames(6)
	var hp := enemy.hp
	input.tap(&"attack_light")
	await frames(3)
	while hero.state == HeroController.State.ATTACK and not GameFeel.is_frozen():
		await get_tree().physics_frame
	check(enemy.hp < hp, "a light reaches somebody 30 px too far away")
	check(plain < 14.0, "with nobody there it only steps %.0f px" % plain)
	check(GameFeel.is_frozen(), "the hit freezes the action")
	var mat := enemy.sprite.material as ShaderMaterial
	check(absf(mat.get_shader_parameter(&"jolt")) > 0.0, "and the enemy shudders")
	await thaw()
	var until := Time.get_ticks_msec() + 120
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
	check(is_zero_approx(mat.get_shader_parameter(&"jolt")), "the shudder stops")
	check(is_equal_approx(Engine.time_scale, 1.0), "time runs on")

	# Thrown at a wall.
	await reset()
	enemy.queue_free()
	var wall := SolidBlock.new()
	wall.size = Vector2(30, 120)
	wall.position = Vector2(start.x + 120.0, start.y - 120.0)
	room.add_child(wall)
	enemy = enemy_at(start.x + 80.0)
	await frames(6)
	enemy.take_hit(_throw())
	await thaw()
	var splat := false
	var ticks := 0
	while enemy.state == Enemy.State.LAUNCHED and ticks < 90:
		await get_tree().process_frame
		if enemy.velocity.x < 0.0:
			splat = true
		if not GameFeel.is_frozen():
			ticks += 1
	check(splat, "a thrown enemy splats on a wall and drops off it")
	wall.queue_free()
	enemy.queue_free()

	# Thrown at a friend.
	await reset()
	enemy = enemy_at(start.x + 40.0)
	var friend := enemy_at(start.x + 85.0)
	var brute := enemy_at(start.x + 100.0)
	brute.heavy = true
	await frames(6)
	enemy.take_hit(_throw())
	var fell := false
	for i in 60:
		await thaw()
		await get_tree().physics_frame
		fell = fell or friend.state == Enemy.State.HURT
	check(fell, "a thrown enemy bowls another over")
	check(friend.hp == friend.max_hp, "which costs it no health")
	check(brute.state != Enemy.State.HURT and is_zero_approx(brute.velocity.x), "a heavy enemy doesn't budge")
	for e: Enemy in [enemy, friend, brute]:
		e.queue_free()

	# A killing blow holds longer than an ordinary one.
	await reset()
	enemy = enemy_at(start.x + 40.0)
	enemy.hp = 1
	await frames(6)
	var hit := _throw()
	hit.hitstop = 0.0
	hit.source = hero
	var before := Time.get_ticks_msec()
	enemy.take_hit(hit)
	await thaw()
	check(Time.get_ticks_msec() - before >= int(Enemy.KILL_STOP * 900.0), "a killing blow freezes for %d ms" % (Time.get_ticks_msec() - before))


func _throw() -> HitInfo:
	var hit := HitInfo.new()
	hit.damage = 5
	hit.facing = 1
	hit.knockback = Vector2(220, -170)
	hit.launches = true
	return hit
