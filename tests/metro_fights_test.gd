extends Node
## Headless test of the Glass Choir: zealots that wait under water and drain the
## super meter, chanters that shield the others, and the trap at the Loom shrine
## from start to finish: the Refrain and its bells, the Choir rising, a restart
## after the party falls, Astrella, and what the crew has afterwards.
## Run:  godot --headless --path . --fixed-fps 60 res://tests/metro_fights_test.tscn

var failures: Array[String] = []
var level: FloodedMetroLevel
var hero: HeroController
var trap: ChoirTrap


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


func hit(damage: int, facing := 1) -> HitInfo:
	var h := HitInfo.new()
	h.damage = damage
	h.facing = facing
	h.knockback = Vector2(80 * facing, -40)
	h.hitstun = 0.3
	h.source = hero
	return h


func keep_safe() -> void:
	Party.restore_hp()
	hero.hp = Party.get_hp(hero.hero.id)
	hero._invulnerable = 5.0


## Wait until cond() is true, keeping the hero alive. False after `limit` frames.
func until(cond: Callable, limit: int) -> bool:
	for i in limit:
		keep_safe()
		await get_tree().physics_frame
		if cond.call():
			return true
	return false


## Start skips a scene.
func skip_scene() -> void:
	await frames(20)
	trap.scene.skipped = true
	await frames(10)


func spawn(id: String, at: Vector2) -> Enemy:
	var e := (load("res://scenes/enemies/%s.tscn" % id) as PackedScene).instantiate() as Enemy
	e.position = at
	level.add_child(e)
	return e


func strike(bell: ChoirBell) -> void:
	bell.take_hit(hit(5))


func _run() -> void:
	Party.reset()
	level = load("res://scenes/levels/flooded_metro.tscn").instantiate()
	for path in ["Enemies", "Stage/Ambushes", "Stage/Story", "Stage/Hazards"]:
		level.get_node(path).free()
	add_child(level)
	hero = level.hero
	hero.input = ScriptedInput.new()
	trap = level.boss
	await frames(10)
	print("Glass Choir fights test")

	# Zealot: out of the water when you're near, and the siphon takes the meter.
	hero.global_position = Vector2(1700, 0)
	var z := (load("res://scenes/enemies/choir_zealot.tscn") as PackedScene).instantiate() as ChoirZealot
	z.submerged = true
	z.position = Vector2(1300, 0)
	level.add_child(z)
	await frames(30)
	check(z.under_water() and not z.take_hit(hit(5)), "a zealot under water can't be seen or hit")
	hero.global_position = Vector2(1400, 0)
	await frames(20)
	check(not z.under_water(), "it stands up when a hero is close")
	z.frozen = true
	hero._set_ember(80.0)
	hero._invulnerable = 0.0
	Bolt.fire(level, hero.global_position + Vector2(-60, -36), Vector2(200, 0), {"size": Vector2(14, 18), "damage": 6, "ember_drain": z.pulse_drain, "source": z})
	await frames(40)
	check(hero.ember <= 80.0 - z.pulse_drain + 5.0, "the siphon pulse takes super meter (%.0f left of 80)" % hero.ember)
	z.frozen = false
	keep_safe()
	hero.global_position = z.global_position + Vector2(60, 0)
	check(await until(func() -> bool: return z.current_move != null and z.current_move.id == &"thrust", 300), "it thrusts up close")

	# Chanter: shields the zealot, and a hit stops it.
	hero.global_position = Vector2(1500, 0)
	var c := spawn("choir_chanter", Vector2(1250, 0)) as ChoirChanter
	check(await until(func() -> bool: return c.state == Enemy.State.WINDUP and c.current_move.id == &"chant", 400), "the chanter starts to chant")
	c.take_hit(hit(3))
	await frames(5)
	check(c.current_move == null and not z.aegis_up(), "a hit stops the chant")
	check(await until(func() -> bool: return z.aegis_up(), 700), "left alone, the chant shields the zealot")
	z.free()
	c.free()

	# With Astral Sight, winding up shows a weak point.
	var t := spawn("trooper", Vector2(1250, 0))
	await frames(3)
	t.frozen = true
	t.state = Enemy.State.WINDUP
	check(not t.star_shows(), "no weak points before Astral Sight")
	Party.mark(AstralSight.MARK)
	check(t.star_shows(), "with it, a wind-up shows one")
	t.free()
	Party.keepsakes.erase(AstralSight.MARK)

	# The trap.
	check(trap.phase == 0 and trap.cantor == null, "the shrine is empty")
	await enter()
	check(trap.phase == 1 and is_instance_valid(trap.cantor) and trap.cantor.frozen, "crossing the hall springs the trap")
	await skip_scene()
	check(not trap.scene.playing and trap.bar.visible and not trap.cantor.frozen, "the talk can be skipped and the fight begins")
	var moves := {}
	await until(func() -> bool:
		trap._next_refrain = 9.0
		if trap.cantor.current_move:
			moves[trap.cantor.current_move.id] = true
		hero.global_position.x = clampf(trap.cantor.global_position.x + 330.0 * sin(Engine.get_physics_frames() * 0.012), trap.arena_left + 40.0, trap.arena_right - 40.0)
		return moves.size() >= 5, 3000)
	check(moves.size() >= 5, "the Cantor mixes moves (%s)" % ", ".join(moves.keys()))

	# The Refrain: missed, then broken.
	await calm()
	trap.start_refrain()
	check(trap.ringing() == 1 and trap.cantor.singing, "one bell rings with the Refrain")
	var before := trap.cantor.hp
	trap.cantor.take_hit(hit(20))
	check(trap.cantor.hp == before, "nothing reaches the Cantor at the altar")
	hero._set_ember(60.0)
	for i in 400:
		if trap.refrain_left <= 0.0:
			break
		hero._invulnerable = 1.0 if trap.refrain_left > 0.2 else 0.0
		await get_tree().physics_frame
	await frames(3)
	check(hero.ember < 5.0 and not trap.cantor.singing, "missing the bell empties the super meter (%.0f)" % hero.ember)
	await calm()
	trap.start_refrain()
	for bell in trap.bells:
		strike(bell)
	check(trap.refrain_left == 0.0 and trap.cantor.state == Enemy.State.STAGGER, "striking it breaks the chant and stuns the Cantor")

	# The party falls: it all starts over.
	for h in Party.roster:
		Party.set_hp(h.id, 0)
	hero._invulnerable = 0.0
	hero.take_hit(hit(99999, -1))
	check(await wait_for(func() -> bool: return trap.phase == 0, 500), "the party falling resets the trap")
	check(trap.cantor == null and trap.bells.is_empty(), "and clears the hall")
	keep_safe()
	await frames(60)
	check(hero.global_position.x < trap.trigger_x, "the hero is back before the shrine")
	await enter()
	await skip_scene()
	check(trap.phase == 1 and not trap.cantor.frozen, "it starts again")

	# 60%: the Choir rises.
	await calm()
	trap.cantor.take_hit(hit(trap.cantor.hp - int(trap.cantor.max_hp * 0.58)))
	check(await until(func() -> bool: return trap.phase == 2, 120) and trap._living().size() == 3, "at 60%% the Choir rises (%d)" % trap._living().size())
	await calm()
	trap.start_refrain()
	check(trap.ringing() == 2, "now both bells ring")
	strike(trap.bells[0])
	check(trap.refrain_left > 0.0, "one isn't enough")
	strike(trap.bells[1])
	check(trap.refrain_left == 0.0, "both are")

	# 30%: the shrine takes hold, and somebody comes.
	await until(func() -> bool: return trap.cantor.state != Enemy.State.STAGGER and not trap.cantor.under_water(), 400)
	trap.cantor.take_hit(hit(9999))
	check(trap.cantor.hp >= int(trap.cantor.max_hp * 0.3) - 1, "the Cantor can't fall yet (%d of %d)" % [trap.cantor.hp, trap.cantor.max_hp])
	check(trap.scene.playing, "the shrine has the hero")
	check(await until(func() -> bool: return is_instance_valid(trap.astrella), 1800), "Astrella comes down")
	check(await until(func() -> bool: return trap.cantor.alone, 2400), "her light breaks the shrine")
	check(trap.bells.all(func(b: ChoirBell) -> bool: return b.broken) and trap._living().is_empty(), "the bells and the Choir with it")
	var beaten := trap._allies.duplicate()
	await frames(120)
	check(beaten.all(func(e: Variant) -> bool: return not is_instance_valid(e)), "and none of them is left standing")
	check(hero.sprite.modulate.a > 0.9, "the hero doesn't flicker while she talks")
	check(await until(func() -> bool: return not trap.scene.playing, 2400), "the last part is the hero's")
	check(not Party.has_mark(&"metro_choir_broken"), "it isn't over yet")
	await frames(30)
	trap.cantor.take_hit(hit(9999))
	check(await until(func() -> bool: return trap.scene.playing, 300), "the Cantor falls and the crew talks")
	check(await until(func() -> bool: return trap._crew.size() == 3, 2400), "everybody in the crew is there")
	check(await until(func() -> bool: return not trap._walls.size() and not trap.scene.playing, 6000), "the hall opens and the hero can move")
	check(Party.has_mark(&"metro_choir_broken") and AstralSight.awake(), "the crew has Astral Sight")
	for item in get_tree().root.find_children("*", "ItemPickup", true, false):
		if item.item_id == &"mirror_mask":
			hero.global_position = item.global_position
	await frames(20)
	check(Party.owned.has(&"mirror_mask"), "and the Cantor's mask")
	await frames(150)
	check(not is_instance_valid(trap.astrella), "Astrella is gone")
	check(not level.get_node("People/Kneeler1").sprite.visible, "nobody kneels here any more")

	# The way out.
	hero.global_position = level.get_node("Relay").global_position
	hero.velocity = Vector2.ZERO
	await frames(30)
	check(level.get_node("UI/ClearPanel").visible, "the lift ends the chapter")
	print("%d failure(s)" % failures.size())
	Sfx.stop_all()
	await frames(5)
	get_tree().quit(1 if failures.size() > 0 else 0)


func enter() -> void:
	hero.global_position = Vector2(trap.trigger_x + 20.0, trap.floor_y)
	hero.velocity = Vector2.ZERO
	await frames(4)


## Wait until the Cantor is standing about, with no Refrain due.
func calm() -> void:
	await until(func() -> bool:
		trap._next_refrain = 60.0
		return trap.refrain_left <= 0.0 and trap.cantor.state in [Enemy.State.IDLE, Enemy.State.CHASE] and not trap.cantor.is_busy() and not trap.cantor.under_water() and not trap.cantor.singing, 1500)


## Like until(), but lets the hero come to harm.
func wait_for(cond: Callable, limit: int) -> bool:
	for i in limit:
		await get_tree().physics_frame
		if cond.call():
			return true
	return false
