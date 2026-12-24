extends Node
## Headless test of Dock 19's fighters: the burner's flame and its tank, the
## loader's charge, and the duel with Ignis from start to finish: he reads a
## repeated attack, the two of them lock, Renji falls and it starts over, and
## Sakura ends it with the manifest in the crew's hands.
## Run:  godot --headless --path . res://tests/dock19_fights_test.tscn

var failures: Array[String] = []
var level: Dock19Level
var hero: HeroController
var duel: IgnisDuel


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
	duel.scene.skipped = true
	await frames(60)


func spawn(id: String, at: Vector2) -> Enemy:
	var e := (load("res://scenes/enemies/%s.tscn" % id) as PackedScene).instantiate() as Enemy
	e.position = at
	level.add_child(e)
	return e


func _run() -> void:
	Party.reset()
	level = load("res://scenes/levels/dock19.tscn").instantiate()
	for path in ["Enemies", "Stage/Ambushes", "Stage/Story", "Stage/Hazards", "Stage/SearchLights"]:
		if level.has_node(path):
			level.get_node(path).free()
	add_child(level)
	hero = level.hero
	hero.input = ScriptedInput.new()
	duel = level.boss
	await frames(10)
	print("Dock 19 fights test")

	# Burner: fire can't be stood in, and the tank is soft.
	hero.global_position = Vector2(5000, 0)
	var b := spawn("burner", Vector2(5070, 0))
	check(await until(func() -> bool: return b.current_move != null and b.current_move.id == &"spray", 400), "the burner sprays up close")
	keep_safe()
	hero._invulnerable = 0.0
	var before := hero.hp
	await frames(70)
	check(hero.hp < before, "standing in the flame burns")
	keep_safe()
	b.state = Enemy.State.IDLE
	b.facing = -1
	var hp := b.hp
	b.take_hit(hit(6, 1))
	var front := hp - b.hp
	b.facing = 1
	hp = b.hp
	b.take_hit(hit(6, 1))
	check(hp - b.hp == front * 2, "a hit on the tank does double (%d, %d)" % [front, hp - b.hp])
	b.free()

	# Loader: let it run into the wall.
	hero.global_position = Vector2(5480, -50)
	var m := spawn("loader_mech", Vector2(5380, 0)) as LoaderMech
	await frames(5)
	m.facing = 1
	m._go(m._haul)
	check(await until(func() -> bool: return m.state == Enemy.State.STAGGER, 300), "a charging loader that hits a crate goes down")
	m.free()
	hero.global_position = Vector2(5480, -50)

	# The duel. Sakura is leading, so Renji has to step up.
	Party.cycle_lead()
	await frames(5)
	check(duel.phase == 0, "Ignis isn't there yet")
	hero.global_position = Vector2(duel.trigger_x + 20.0, duel.floor_y)
	await frames(4)
	check(duel.phase == 1 and is_instance_valid(duel.ignis) and duel.ignis.frozen, "crossing the deck starts the scene")
	check(Party.lead.id == &"renji" and hero.fights_alone and not hero.can_switch, "it's Renji's fight, alone")
	await skip_scene()
	check(not duel.scene.playing and duel.bar.visible and not duel.ignis.frozen, "the scene can be skipped and the fight begins")
	for row: StringName in [&"lock", &"flustered", &"throw", &"leave", &"heavy_windup", &"special_windup", &"super_windup"]:
		check(duel.ignis._has_anim(row), "his sheet has the %s row" % row)
	var moves := {}
	await until(func() -> bool:
		if duel.ignis.current_move:
			moves[duel.ignis.current_move.id] = true
		return moves.size() >= 4, 2400)
	check(moves.size() >= 4, "Ignis mixes his moves (%s)" % ", ".join(moves.keys()))
	check(duel.ignis.global_position.x > duel.arena_left - 20.0 and duel.ignis.global_position.x < duel.arena_right + 20.0, "he stays on the deck")

	# Renji falls: nobody tags in, and it starts over without the long scene.
	hero._invulnerable = 0.0
	hero.take_hit(hit(99999, -1))
	check(await wait_for(func() -> bool: return duel.phase == 0, 400), "Renji falling resets the duel")
	check(duel.ignis == null and hero.can_switch and not hero.fights_alone, "and gives the crew back")
	keep_safe()
	await frames(60)
	check(hero.global_position.x < duel.trigger_x, "the hero is back before the deck")
	hero.global_position = Vector2(duel.trigger_x + 20.0, duel.floor_y)
	await frames(4)
	await skip_scene()
	check(duel.phase == 1 and not duel.ignis.frozen, "the duel starts again")

	# He knows Renji's moves.
	var read := [false]
	duel.ignis.read_you.connect(func(_first: bool) -> void: read[0] = true)
	var swing := AttackData.new()
	swing.id = &"light1"
	for i in 6:
		if read[0]:
			break
		await until(func() -> bool: return not duel.ignis.is_busy(), 200)
		hero.global_position = duel.ignis.global_position + Vector2(-40, 0)
		hero.facing = 1
		hero.current_attack = swing
		duel.ignis.take_hit(hit(4, 1))
	check(read[0], "the same attack three times gets read")
	hero.current_attack = null

	# 65%: they lock. Then the deck burns.
	await until(func() -> bool: return not duel.ignis.is_busy(), 300)
	duel.ignis.hp = int(duel.ignis.max_hp * 0.66)
	duel.ignis.take_hit(hit(200))
	check(await until(func() -> bool: return duel.scene.playing, 200), "at 65% they lock blades")
	await frames(3)
	check(duel.ignis.sprite.animation == &"lock", "and Ignis leans into it")
	await skip_scene()
	check(await until(func() -> bool: return duel.phase == 2, 120) and duel.fires.size() == 3, "the deck starts to burn through")
	check(duel.ignis.angry, "and Ignis stops holding back")

	# 30%: nobody can go lower than that.
	await until(func() -> bool: return not duel.ignis.is_busy(), 300)
	duel.ignis.take_hit(hit(9999))
	check(duel.ignis.hp >= int(duel.ignis.max_hp * 0.3) - 1, "Ignis can't be killed (%d of %d)" % [duel.ignis.hp, duel.ignis.max_hp])
	check(await until(func() -> bool: return is_instance_valid(duel.sakura), 200), "Sakura steps in")
	check(duel.fires.is_empty() or not is_instance_valid(duel.fires[0]), "the fires are out for the talk")
	await skip_scene()
	check(await until(func() -> bool: return not duel._walls.size() and not duel.scene.playing, 600), "the deck opens and the hero can move")
	check(Party.has_mark(&"dock19_manifest") and Party.lore_found.has(&"dock19_manifest"), "the crew has the manifest")
	check(Party.owned.has(&"slag_wraps"), "and Ignis's old wraps")
	check(hero.can_switch and not hero.fights_alone, "the crew can switch again")
	await frames(120)
	check(not is_instance_valid(duel.ignis), "Ignis is gone")

	# The way out.
	hero.global_position = level.get_node("Relay").global_position
	hero.velocity = Vector2.ZERO
	await frames(30)
	check(level.get_node("UI/ClearPanel").visible, "the pier ends the chapter")
	print("%d failure(s)" % failures.size())
	Sfx.stop_all()
	await frames(5)
	get_tree().quit(1 if failures.size() > 0 else 0)


## Like until(), but lets the hero come to harm.
func wait_for(cond: Callable, limit: int) -> bool:
	for i in limit:
		await get_tree().physics_frame
		if cond.call():
			return true
	return false
