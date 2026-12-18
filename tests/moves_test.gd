extends Node
## Headless test of Renji's extended moveset in the test room: Flame Dash,
## dodge, guard and parry into Ember Counter, ledge grab and climb, rising
## flame, falling ember, Ashfall and death. Run:
##   godot --headless --path . res://tests/moves_test.tscn

var failures: Array[String] = []
var room: Node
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


func settle() -> void:
	input.axis = 0.0
	input.held.clear()
	await frames(50)


func _run() -> void:
	room = load("res://scenes/rooms/test_room.tscn").instantiate()
	add_child(room)
	hero = room.get_node("Hero")
	hero.input = input
	for t in room.get_tree().get_nodes_in_group(&"enemy"):
		t.process_mode = Node.PROCESS_MODE_DISABLED
		t.position.y += 5000.0
	await frames(20)
	print("Renji moveset test")
	var floor_y := hero.global_position.y
	var start := hero.global_position

	# Flame Dash on the ground, then once in the air.
	var x0 := hero.global_position.x
	hero.facing = 1
	input.tap(&"dash")
	await frames(2)
	check(hero.state == HeroController.State.DASH and hero.sprite.animation == &"flame_dash", "dash starts Flame Dash")
	check(not get_tree().get_nodes_in_group(&"attack_light").is_empty(), "Flame Dash lights up the scene")
	check(not get_tree().get_nodes_in_group(&"attack_particles").is_empty(), "Flame Dash throws particles")
	await frames(14)
	check(hero.global_position.x - x0 > 60.0, "Flame Dash covers ground (%.0f px)" % (hero.global_position.x - x0))
	await settle()
	input.press(&"jump")
	await frames(10)
	input.tap(&"dash")
	await frames(3)
	check(hero.state == HeroController.State.DASH, "dash works in the air")
	await frames(20)
	input.tap(&"dash")
	await frames(3)
	check(hero.state != HeroController.State.DASH, "only one air dash per jump")
	input.release(&"jump")
	await settle()

	# Dodge roll with i-frames.
	x0 = hero.global_position.x
	hero.facing = 1
	input.tap(&"dodge")
	await frames(3)
	check(hero.sprite.animation == &"dodge" and hero._invulnerable > 0.0, "dodge rolls with invulnerability")
	await frames(20)
	var renji_dodge_dx := absf(hero.global_position.x - x0)
	check(renji_dodge_dx > 30.0, "dodge moves the hero")
	await settle()

	# Guard: a block takes no damage; a hit just after guard goes up is a parry.
	var hp0 := hero.hp
	input.press(&"guard")
	await frames(20)
	check(hero.state == HeroController.State.GUARD and hero.sprite.animation == &"block", "holding guard blocks")
	var hit := HitInfo.new()
	hit.damage = 10
	hit.facing = -hero.facing
	hit.knockback = Vector2(-100 * hero.facing, 0)
	hero.take_hit(hit)
	await frames(2)
	check(hero.hp == hp0 and hero.sprite.animation == &"block_hit", "a blocked hit does no damage")
	input.release(&"guard")
	await frames(10)
	input.press(&"guard")
	await frames(2)
	var hit2 := HitInfo.new()
	hit2.damage = 10
	hit2.facing = -hero.facing
	hero.take_hit(hit2)
	await frames(2)
	check(hero.sprite.animation == &"parry" and hero.hp == hp0, "guarding just in time parries")
	input.release(&"guard")
	input.tap(&"attack_light")
	await frames(3)
	check(hero.current_attack != null and hero.current_attack.id == &"ember_counter", "light after a parry is the Ember Counter")
	await settle()

	# Rising flame and falling ember.
	input.press(&"move_up")
	input.tap(&"attack_heavy")
	await frames(4)
	check(hero.sprite.animation == &"rising_flame" and hero.velocity.y < 0.0, "up + heavy launches with rising flame")
	input.release(&"move_up")
	await frames(6)
	input.tap(&"attack_heavy")
	var dove := false
	for i in 40:
		await get_tree().physics_frame
		if hero.current_attack != null and hero.current_attack.id == &"falling_ember":
			dove = true
			break
	check(dove, "heavy during rising flame chains into the falling ember dive")
	await frames(60)
	check(hero.is_on_floor(), "falling ember ends on landing")
	await settle()

	# Ledge grab and climb on a wall built for the test.
	var wall := SolidBlock.new()
	wall.size = Vector2(120, 90)
	wall.position = Vector2(start.x + 60, floor_y - 90)
	room.add_child(wall)
	await frames(2)
	hero.global_position = Vector2(start.x + 60 - hero.hero.body_size.x * 0.5 - 1.0, floor_y - 30)
	hero.velocity = Vector2(0, 80)
	hero.facing = 1
	input.axis = 1.0
	var grabbed := false
	for i in 40:
		await get_tree().physics_frame
		if hero.state == HeroController.State.LEDGE:
			grabbed = true
			break
	check(grabbed and hero.sprite.animation == &"ledge_grab", "falling against a wall top grabs the ledge")
	input.axis = 0.0
	input.tap(&"jump")
	await frames(3)
	check(hero.state == HeroController.State.CLIMB, "jump climbs up")
	await frames(40)
	check(hero.state == HeroController.State.MOVE and hero.global_position.y < floor_y - 80.0, "climbing ends standing on top (%.0f px up)" % (floor_y - hero.global_position.y))
	wall.queue_free()
	hero.global_position = start
	await settle()

	# Ashfall from a full ember meter.
	# Sakura Wave special (Shift / I / RT): particle crescent projectile that hits at range and stops on walls.
	var dummy: Trooper = room.get_node("Dummy")
	dummy.process_mode = Node.PROCESS_MODE_INHERIT
	hero.global_position = start
	hero.facing = 1
	dummy.global_position = start + Vector2(180.0, 0.0)
	var dummy_hp0 := dummy.hp
	await settle()
	input.tap(&"dash")
	await frames(2)
	check(hero.current_attack != null and hero.current_attack.id == &"sakura_wave", "special button starts Sakura Wave")
	var wave_node: Node = null
	var wave_emitters := 0
	for i in 12:
		await get_tree().physics_frame
		var waves := get_tree().get_nodes_in_group(&"hero_projectile")
		if not waves.is_empty():
			wave_node = waves[0]
			for child in wave_node.find_children("*", "CPUParticles2D", true, false):
				if (child as CPUParticles2D).emitting:
					wave_emitters += 1
			break
	check(wave_node != null, "Sakura Wave spawns a travelling wave projectile")
	check(wave_emitters >= 2, "Sakura Wave uses particle emitters for the crescent and petals (%d)" % wave_emitters)
	await frames(35)
	check(dummy.hp < dummy_hp0, "Sakura Wave damages a target at range (%d -> %d)" % [dummy_hp0, dummy.hp])
	check(hero.global_position.x < start.x + 80.0, "Sakura Wave is a ranged special, not a full-room dash")

	# Wall blocks Sakura Wave before it reaches a target behind it.
	var shield_wall := SolidBlock.new()
	shield_wall.size = Vector2(24, 90)
	shield_wall.position = Vector2(start.x + 85.0, floor_y - 90.0)
	room.add_child(shield_wall)
	hero.global_position = start
	hero.facing = 1
	await settle()
	var dummy_hp_wall := dummy.hp
	input.tap(&"dash")
	await frames(40)
	check(dummy.hp == dummy_hp_wall and get_tree().get_nodes_in_group(&"hero_projectile").is_empty(), "walls stop Sakura Wave")
	shield_wall.queue_free()

	# Sakura Wave also works in mid-air (like her tunnel catwalk shot).
	hero.global_position = start
	await settle()
	dummy.global_position = start + Vector2(160.0, -55.0)
	var dummy_hp_air := dummy.hp
	input.press(&"jump")
	await frames(10)
	input.tap(&"dash")
	await frames(30)
	input.release(&"jump")
	check(dummy.hp < dummy_hp_air, "Sakura Wave fires in mid-air")
	dummy.process_mode = Node.PROCESS_MODE_DISABLED
	dummy.position.y += 5000.0
	await settle()

	hero.ember = HeroController.EMBER_MAX
	input.tap(&"super")
	await frames(3)
	check(hero.sprite.animation == &"super" and hero.ember == 0.0, "a full meter lets Ashfall out")
	await frames(90)
	check(hero.state == HeroController.State.MOVE, "Ashfall ends")
	await settle()

	# Renji has no air jump; Sakura has Petal Jump (one double jump) and a faster dodge.
	input.press(&"jump")
	await frames(14)
	input.release(&"jump")
	await frames(4)
	input.tap(&"jump")
	await frames(2)
	check(hero.velocity.y > -200.0, "Renji cannot double jump")
	await settle()

	input.tap(&"switch_hero")
	await frames(45)
	check(hero.hero.id == &"sakura", "switched to Sakura")
	check(hero.hero.run_speed > 175.0, "Sakura runs faster than Renji")
	check(Party.equipped(&"sakura", &"weapon") != null and Party.equipped(&"sakura", &"weapon").id == &"kurogane_blade", "Sakura starts with the Kurogane Blade")

	# Sakura's 4-hit speed light combo and 3-hit air combo.
	hero.global_position = start
	await settle()
	var seen_light := {}
	for n in 4:
		input.tap(&"attack_light")
		for f in 10:
			await get_tree().physics_frame
			if hero.current_attack:
				seen_light[hero.current_attack.id] = true
	await settle()
	check(seen_light.has(&"light2") and seen_light.has(&"light3") and seen_light.has(&"light4"), "Sakura chains a 4-hit rapid light combo %s" % str(seen_light.keys()))

	hero.global_position = start
	await settle()
	input.press(&"jump")
	await frames(10)
	var seen_air := {}
	for n in 3:
		input.tap(&"attack_light")
		for f in 8:
			await get_tree().physics_frame
			if hero.current_attack:
				seen_air[hero.current_attack.id] = true
	input.release(&"jump")
	await settle()
	check(seen_air.has(&"air") and seen_air.has(&"air2") and seen_air.has(&"air3"), "Sakura chains a 3-hit air combo %s" % str(seen_air.keys()))

	# Blossom Spiral into Petal Dive, parry into Blossom Counter, and Kurogane Storm super.
	hero.global_position = start
	await settle()
	input.press(&"move_up")
	input.tap(&"attack_heavy")
	await frames(4)
	check(hero.sprite.animation == &"blossom_spiral" and hero.velocity.y < 0.0, "Sakura up + heavy launches with Blossom Spiral")
	input.release(&"move_up")
	await frames(5)
	input.tap(&"attack_heavy")
	var sakura_dove := false
	for i in 35:
		await get_tree().physics_frame
		if hero.current_attack != null and hero.current_attack.id == &"petal_dive":
			sakura_dove = true
			break
	check(sakura_dove, "Blossom Spiral chains into Petal Dive")
	await frames(50)
	await settle()

	hero.global_position = start
	await settle()
	input.press(&"guard")
	await frames(2)
	var s_hit := HitInfo.new()
	s_hit.damage = 8
	s_hit.facing = -hero.facing
	hero.take_hit(s_hit)
	await frames(2)
	input.release(&"guard")
	input.tap(&"attack_light")
	await frames(3)
	check(hero.current_attack != null and hero.current_attack.id == &"blossom_counter", "Sakura parries into Blossom Counter")
	await settle()

	# Sakura Wave special (Shift / I / RT): particle crescent projectile that hits at range and stops on walls.
	var dummy: Trooper = room.get_node("Dummy")
	dummy.process_mode = Node.PROCESS_MODE_INHERIT
	hero.global_position = start
	hero.facing = 1
	dummy.global_position = start + Vector2(180.0, 0.0)
	var dummy_hp0 := dummy.hp
	await settle()
	input.tap(&"dash")
	await frames(2)
	check(hero.current_attack != null and hero.current_attack.id == &"sakura_wave", "special button starts Sakura Wave")
	var wave_node: Node = null
	var wave_emitters := 0
	for i in 12:
		await get_tree().physics_frame
		var waves := get_tree().get_nodes_in_group(&"hero_projectile")
		if not waves.is_empty():
			wave_node = waves[0]
			for child in wave_node.find_children("*", "CPUParticles2D", true, false):
				if (child as CPUParticles2D).emitting:
					wave_emitters += 1
			break
	check(wave_node != null, "Sakura Wave spawns a travelling wave projectile")
	check(wave_emitters >= 2, "Sakura Wave uses particle emitters for the crescent and petals (%d)" % wave_emitters)
	await frames(35)
	check(dummy.hp < dummy_hp0, "Sakura Wave damages a target at range (%d -> %d)" % [dummy_hp0, dummy.hp])
	check(hero.global_position.x < start.x + 80.0, "Sakura Wave is a ranged special, not a full-room dash")

	# Wall blocks Sakura Wave before it reaches a target behind it.
	var shield_wall := SolidBlock.new()
	shield_wall.size = Vector2(24, 90)
	shield_wall.position = Vector2(start.x + 85.0, floor_y - 90.0)
	room.add_child(shield_wall)
	hero.global_position = start
	hero.facing = 1
	await settle()
	var dummy_hp_wall := dummy.hp
	input.tap(&"dash")
	await frames(40)
	check(dummy.hp == dummy_hp_wall and get_tree().get_nodes_in_group(&"hero_projectile").is_empty(), "walls stop Sakura Wave")
	shield_wall.queue_free()

	# Sakura Wave also works in mid-air (like her tunnel catwalk shot).
	hero.global_position = start
	await settle()
	dummy.global_position = start + Vector2(160.0, -55.0)
	var dummy_hp_air := dummy.hp
	input.press(&"jump")
	await frames(10)
	input.tap(&"dash")
	await frames(30)
	input.release(&"jump")
	check(dummy.hp < dummy_hp_air, "Sakura Wave fires in mid-air")
	dummy.process_mode = Node.PROCESS_MODE_DISABLED
	dummy.position.y += 5000.0
	await settle()

	hero.ember = HeroController.EMBER_MAX
	input.tap(&"super")
	await frames(3)
	check(hero.current_attack != null and hero.current_attack.id == &"kurogane_storm" and hero.ember == 0.0, "Sakura unleashes Kurogane Storm from a full meter")
	await frames(80)
	await settle()

	hero.global_position = start
	await settle()
	x0 = hero.global_position.x
	hero.facing = 1
	input.tap(&"dodge")
	await frames(23)
	var sakura_dodge_dx := absf(hero.global_position.x - x0)
	check(sakura_dodge_dx > renji_dodge_dx + 10.0, "Sakura's Petal Step dodge covers more ground than Renji's roll (%.0f vs %.0f px)" % [sakura_dodge_dx, renji_dodge_dx])
	hero.global_position = start
	await settle()

	input.press(&"jump")
	await frames(14)
	input.release(&"jump")
	await frames(6)
	input.tap(&"jump")
	await frames(2)
	check(hero.velocity.y < -300.0 and hero.sprite.animation == &"petal_jump", "Sakura Petal Jumps in mid-air")
	await frames(12)
	input.tap(&"jump")
	await frames(2)
	check(hero.velocity.y > -200.0, "Sakura only gets one Petal Jump per jump")
	await settle()

	# Chaining traversal abilities: Renji air Flame Dash -> tag Sakura -> Petal Jump,
	# and switching mid-air after Petal Jump must not refund another air jump.
	input.tap(&"switch_hero")
	await frames(45)
	check(hero.hero.id == &"renji", "switched back to Renji")
	hero.global_position = Vector2(900.0, floor_y)
	await settle()
	hero.global_position = Vector2(900.0, floor_y - 260.0)
	hero.velocity = Vector2.ZERO
	await frames(2)
	input.tap(&"dash")
	await frames(20)
	input.tap(&"switch_hero")
	await frames(2)
	check(hero.hero.id == &"sakura" and not hero.is_on_floor(), "tagged Sakura in mid-air after Flame Dash")
	input.tap(&"jump")
	await frames(2)
	check(hero.velocity.y < -300.0, "Sakura can Petal Jump after Renji's air Flame Dash")
	await frames(25)
	input.tap(&"switch_hero")
	await frames(26)
	input.tap(&"switch_hero")
	await frames(2)
	check(hero.hero.id == &"sakura" and not hero.is_on_floor(), "switched Renji and back to Sakura while still airborne")
	input.tap(&"jump")
	await frames(2)
	check(hero.velocity.y > -200.0, "mid-air hero switching does not refund Petal Jump")
	hero.global_position = start
	await settle()
	if hero.hero.id != &"renji":
		input.tap(&"switch_hero")
		await frames(45)

	# Death animation.
	hero.hp = 1
	Party.set_hp(hero.hero.id, 1)
	var kill := HitInfo.new()
	kill.damage = 99
	hero.take_hit(kill)
	await frames(2)
	check(hero.state == HeroController.State.DEAD and hero.sprite.animation == &"death", "losing all HP plays the death animation")

	print("%d failure(s)" % failures.size())
	get_tree().quit(1 if failures.size() > 0 else 0)
