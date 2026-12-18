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
	input.tap(&"dodge")
	await frames(3)
	check(hero.sprite.animation == &"dodge" and hero._invulnerable > 0.0, "dodge rolls with invulnerability")
	await frames(20)
	check(absf(hero.global_position.x - x0) > 30.0, "dodge moves the hero")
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
	hero.ember = HeroController.EMBER_MAX
	input.tap(&"super")
	await frames(3)
	check(hero.sprite.animation == &"super" and hero.ember == 0.0, "a full meter lets Ashfall out")
	await frames(90)
	check(hero.state == HeroController.State.MOVE, "Ashfall ends")
	await settle()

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
