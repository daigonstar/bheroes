extends Node
## Headless test for per-hero combat identities: Renji's parry/poise, Sakura's
## aerial juggling and air-jump refresh, Kuro's dodge/mark backstab loop, and
## Volt's hover plasma beam and Static burst. Run:
##   godot --headless --path . --fixed-fps 60 res://tests/hero_styles_test.tscn

const HEROES: Array[StringName] = [&"renji", &"sakura", &"kuro", &"volt"]
var TROOPER: PackedScene = null

var failures: Array[String] = []
var room: Node
var hero: HeroController
var input := ScriptedInput.new()
var start := Vector2.ZERO


func _ready() -> void:
	StoryScene.openings = false
	HeroController.crits = false
	for id in HEROES:
		Party.join(id)
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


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
	await frames(25)
	hero.global_position = start if at == Vector2.INF else at
	hero.velocity = Vector2.ZERO
	hero.facing = 1
	hero.edge = 0
	hero._invulnerable = 0.0
	hero._dash_cooldown = 0.0
	hero._dodge_cooldown = 0.0
	Party.restore_hp()
	hero.hp = Party.get_hp(hero.hero.id)
	await frames(4)


func spawn_trooper(x: float, y_offset := 0.0, aegis := 0) -> Trooper:
	if TROOPER == null:
		TROOPER = load("res://scenes/enemies/trooper.tscn")
	var t := TROOPER.instantiate() as Trooper
	t.position = Vector2(x, start.y + y_offset)
	t.aegis_max = aegis
	t.sight_range = 0.0
	t.max_hp = 500
	t.passive = true
	room.add_child(t)
	return t


func make_enemy_hit(damage := 10, launches := false, bite := 0.0) -> HitInfo:
	var h := HitInfo.new()
	h.damage = damage
	h.facing = -1
	h.hitstun = 0.3
	h.launches = launches
	h.bite = bite
	return h


func _run() -> void:
	room = load("res://scenes/rooms/test_room.tscn").instantiate()
	add_child(room)
	hero = room.get_node("Hero")
	hero.input = input
	hero.follow_party = false
	for t in get_tree().get_nodes_in_group(&"enemy"):
		t.queue_free()
	await frames(15)
	start = Vector2(850.0, hero.global_position.y)

	print("Hero styles test")
	await _test_renji()
	await _test_sakura()
	await _test_kuro()
	await _test_volt()

	print("Result: %s" % ("PASS" if failures.is_empty() else "%d FAILED" % failures.size()))
	Sfx.stop_all()
	await frames(5)
	get_tree().quit(0 if failures.is_empty() else 1)


func _test_renji() -> void:
	print("-- Renji (Vanguard / Counter Brawler)")
	hero.apply_hero(Party.get_hero(&"renji"))
	await reset()

	# 1. Wider parry window (0.22s): guarding for 0.19s still parries.
	input.held[&"guard"] = true
	await frames(11)  # ~0.183s > default 0.16s, <= 0.22s
	var parried_flag := [false]
	hero.parried.connect(func() -> void: parried_flag[0] = true, CONNECT_ONE_SHOT)
	hero.take_hit(make_enemy_hit(10))
	input.held.erase(&"guard")
	check(parried_flag[0], "Renji parries at 0.18s (wider parry window)")
	await reset()

	# 2. Stronger parry_edge_scale than Sakura.
	var t := spawn_trooper(start.x + 36.0)
	await frames(2)
	hero.edge = 1
	var hp_before := t.hp
	var heavy := hero.hero.get_move(&"heavy")
	hero.projectile_hits(heavy, Combat.hitbox_rect(heavy.hitbox, hero.global_position, 1), [], 1)
	var renji_edge_dmg := hp_before - t.hp
	hero.edge = 0
	hp_before = t.hp
	hero.projectile_hits(heavy, Combat.hitbox_rect(heavy.hitbox, hero.global_position, 1), [], 1)
	var renji_plain_dmg := hp_before - t.hp
	check(float(renji_edge_dmg) / maxf(float(renji_plain_dmg), 1.0) >= 1.35,
		"Renji's parry edge scales above base 1.30x (%d vs %d)" % [renji_edge_dmg, renji_plain_dmg])
	t.queue_free()
	await reset()

	# 3. Heavy super-armour: non-launching hit during heavy doesn't interrupt.
	input.press(&"attack_heavy")
	await frames(3)
	var hp0 := hero.hp
	hero.take_hit(make_enemy_hit(8, false))
	check(hero.state == HeroController.State.ATTACK and hero.hp < hp0,
		"Renji takes damage but keeps swinging through a light hit during heavy (state=%d)" % hero.state)
	await reset()


func _test_sakura() -> void:
	print("-- Sakura (Aerial Juggler & Tempo)")
	hero.apply_hero(Party.get_hero(&"sakura"))
	await reset()

	# 1. Air-hit lift: landing air1 while falling bumps velocity.y upward.
	var t := spawn_trooper(start.x + 36.0, -70.0)
	t.uses_gravity = false
	await frames(2)
	hero.global_position = Vector2(start.x, start.y - 70.0)
	hero.velocity = Vector2(0.0, 220.0)
	await frames(1)
	var air1 := hero.hero.get_move(&"air")
	hero._start_attack(air1)
	hero.velocity.y = 220.0
	hero.projectile_hits(air1, Combat.hitbox_rect(air1.hitbox, hero.global_position, 1), [], 1)
	check(hero.velocity.y < 0.0, "Sakura gets upward lift on air hit (vy=%.1f)" % hero.velocity.y)
	await reset()

	# 2. Air-jump refresh on air3 / petal_dive hit (once per jump).
	hero.global_position = Vector2(start.x, start.y - 70.0)
	hero._air_jumps_used = 1
	var air3 := hero.hero.get_move(&"air3")
	hero._start_attack(air3)
	hero.projectile_hits(air3, Combat.hitbox_rect(air3.hitbox, hero.global_position, 1), [], 1)
	check(hero._air_jumps_used == 0, "Sakura refunds petal_jump when air3 lands")
	# Second air3 in the same jump should not refund again.
	hero._air_jumps_used = 1
	hero.projectile_hits(air3, Combat.hitbox_rect(air3.hitbox, hero.global_position, 1), [], 1)
	check(hero._air_jumps_used == 1, "Sakura's air-jump refund only happens once per jump")
	t.queue_free()
	await reset()

	# 3. light4 cancels into sakura_wave on dash press.
	var l4 := hero.hero.get_move(&"light4")
	hero._start_attack(l4)
	await frames(1)
	hero.sprite.frame = l4.cancel_frame
	input.press(&"dash")
	await frames(2)
	check(hero.current_attack != null and hero.current_attack.id == &"sakura_wave",
		"Sakura can cancel light4 into sakura_wave")
	await reset()


func _test_kuro() -> void:
	print("-- Kuro (Dodge & Backstab Assassin)")
	hero.apply_hero(Party.get_hero(&"kuro"))
	await reset()

	# 1. Wider perfect dodge (0.28s): hit at 0.24s still triggers perfect dodge.
	var dodged := [false]
	hero.dodged_past.connect(func(_who: Node) -> void: dodged[0] = true, CONNECT_ONE_SHOT)
	input.press(&"dodge")
	await frames(14)  # ~0.233s > default 0.20s, <= 0.28s
	var fake_attacker := Node2D.new()
	room.add_child(fake_attacker)
	var h := make_enemy_hit(10)
	h.source = fake_attacker
	hero.take_hit(h)
	check(dodged[0], "Kuro triggers perfect dodge at 0.23s (wider dodge window)")
	fake_attacker.queue_free()
	await reset()

	# 2. Star throw marks target; backstab/ambush pops mark for big damage + crit.
	var t := spawn_trooper(start.x + 56.0)
	t.facing = 1  # facing away from Kuro (backstab)
	await frames(2)
	var star := hero.hero.get_move(&"star_throw")
	hero.projectile_hits(star, Combat.hitbox_rect(Rect2(0, -60, 100, 60), hero.global_position, 1), [], 1)
	check(t.has_method(&"is_marked") and t.is_marked(), "Kuro's star_throw marks the enemy")

	var ambush := hero.hero.get_move(&"ambush")
	var last_hit: Array = [null]
	hero.hit_landed.connect(func(_target: Node, hit: HitInfo) -> void: last_hit[0] = hit, CONNECT_ONE_SHOT)
	var hp_marked_before := t.hp
	hero.projectile_hits(ambush, Combat.hitbox_rect(ambush.hitbox, hero.global_position, 1), [], 1)
	var marked_dmg := hp_marked_before - t.hp
	check(t.has_method(&"is_marked") and not t.is_marked(), "Kuro's ambush consumes the mark")
	check(last_hit[0] != null and last_hit[0].crit, "Popping a mark guarantees a crit")

	var hp_plain_before := t.hp
	hero.projectile_hits(ambush, Combat.hitbox_rect(ambush.hitbox, hero.global_position, 1), [], 1)
	var plain_dmg := hp_plain_before - t.hp
	check(marked_dmg > plain_dmg, "Marked ambush hits harder than unmarked (%d vs %d)" % [marked_dmg, plain_dmg])
	t.queue_free()
	await reset()


func _test_volt() -> void:
	print("-- Volt (Mid-Range Tech & Hover Control)")
	hero.apply_hero(Party.get_hero(&"volt"))
	await reset()

	# 1. Firing plasma_beam while hovering stays airborne and lets Volt keep hovering.
	input.press(&"jump")
	await frames(12)
	input.press(&"jump")
	input.held[&"jump"] = true
	await frames(6)
	check(hero._hovering, "Volt is hovering before firing")
	var y_before := hero.global_position.y
	input.press(&"dash")
	await frames(3)
	check(hero.current_attack != null and hero.current_attack.id == &"plasma_beam",
		"Volt fires plasma_beam while hovering")
	await frames(10)
	check(hero.global_position.y - y_before < 12.0 and hero.velocity.y <= hero.hero.hover_sink + 10.0,
		"Volt stays aloft while firing hover plasma_beam (dy=%.1f, vy=%.1f)" % [hero.global_position.y - y_before, hero.velocity.y])
	input.held.erase(&"jump")
	await reset()

	# 2. emp_pulse applies Static; heavy detonates Static for bonus damage + Aegis break.
	var t := spawn_trooper(start.x + 40.0, 0.0, 30)
	t.facing = -1
	await frames(2)
	var emp := hero.hero.get_move(&"emp_pulse")
	hero.projectile_hits(emp, Combat.hitbox_rect(emp.hitbox, hero.global_position, 1), [], 1)
	check(t.has_method(&"is_static") and t.is_static(), "Volt's emp_pulse applies Static")

	var heavy := hero.hero.get_move(&"heavy")
	t.aegis_hp = 0  # compare raw HP damage cleanly
	var hp_static_before := t.hp
	hero.projectile_hits(heavy, Combat.hitbox_rect(heavy.hitbox, hero.global_position, 1), [], 1)
	var static_dmg := hp_static_before - t.hp
	check(t.has_method(&"is_static") and not t.is_static(), "Volt's heavy consumes Static")

	var hp_plain_before := t.hp
	hero.projectile_hits(heavy, Combat.hitbox_rect(heavy.hitbox, hero.global_position, 1), [], 1)
	var plain_dmg := hp_plain_before - t.hp
	check(static_dmg > plain_dmg, "Static burst hits harder than plain heavy (%d vs %d)" % [static_dmg, plain_dmg])
	t.queue_free()
	await reset()
