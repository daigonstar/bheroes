extends Node
## Headless test of Ward-7's fighters: the samurai's stance turns light hits
## aside and breaks to a heavy, the rail-lancer's shot follows its aiming line,
## and the relay captain fight runs start to finish (overclock, Kuro, the
## rail-lance, Volt), and starts over when the party falls.
## Run:  godot --headless --path . res://tests/ward7_fights_test.tscn

var failures: Array[String] = []
var level: Ward7Level
var hero: HeroController
var fight: RelayCaptainFight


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


func hit(damage: int, breaks := false, source: Node2D = null) -> HitInfo:
	var h := HitInfo.new()
	h.damage = damage
	h.facing = 1
	h.knockback = Vector2(80, -40)
	h.hitstun = 0.3
	h.breaks_aegis = breaks
	h.source = source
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


func _run() -> void:
	Party.reset()
	level = load("res://scenes/levels/ward7.tscn").instantiate()
	add_child(level)
	hero = level.hero
	hero.input = ScriptedInput.new()
	fight = level.boss
	fight.introduced = true  # the entrance has its own test (boss_entrances_test)
	level.get_node("Enemies").free()
	level.get_node("Stage/Ambushes").free()
	level.get_node("Stage/SearchLights").free()
	level.get_node("Stage/Story").free()
	await frames(10)
	print("Ward-7 fights test")

	# Samurai: the stance.
	hero.global_position = Vector2(2400, 0)
	var s := (load("res://scenes/enemies/red_samurai.tscn") as PackedScene).instantiate() as RedSamurai
	s.position = Vector2(2470, 0)
	level.add_child(s)
	check(await until(func() -> bool: return s.in_stance, 200), "samurai settles into its stance")
	var hp := s.hp
	s.take_hit(hit(8, false, hero))
	check(s.hp == hp and s.current_move != null and s.current_move.id == &"riposte", "a light hit on the stance is turned aside and answered")
	check(await until(func() -> bool: return s.in_stance, 500), "samurai takes the stance again")
	s.take_hit(hit(20, true, hero))
	check(s.hp < hp and s.state == Enemy.State.STAGGER, "a heavy breaks the stance and leaves it reeling")
	check(await until(func() -> bool: return s.is_busy(), 500), "samurai attacks")
	s.queue_free()

	# Rail-lancer: a line, a lock, a shot.
	var l := (load("res://scenes/enemies/rail_lancer.tscn") as PackedScene).instantiate() as RailLancer
	l.position = Vector2(2700, 0)
	level.add_child(l)
	check(await until(func() -> bool: return l.is_locked(), 300), "rail-lancer aims, then locks")
	var barrel := l._gun_art.global_transform * (RailLancer.BARREL + l._gun_art.offset + SpriteSheet.load_sheet(l.sprite_sheet).anchor + RailLancer.PIVOT)
	check(l._gun_art.visible and barrel.distance_to(l.muzzle()) < 1.0, "the laser leaves from the end of the painted barrel")
	keep_safe()
	hero._invulnerable = 0.0
	var before := hero.hp
	for i in 40:
		await get_tree().physics_frame
	check(hero.hp < before, "standing on the line gets hit")
	check(await until(func() -> bool: return l.is_locked(), 400), "rail-lancer aims again")
	var level_tilt := l._gun_art.rotation
	var spot := hero.global_position
	hero.global_position = Vector2(spot.x, spot.y - 160.0)  # off the line
	keep_safe()
	hero._invulnerable = 0.0
	before = hero.hp
	await frames(24)
	check(hero.hp == before, "leaving the line avoids the shot")
	await until(func() -> bool: return l.current_move == null, 200)
	await until(func() -> bool:
		hero.global_position = Vector2(spot.x, spot.y - 160.0)
		hero.velocity = Vector2.ZERO
		return l.is_locked(), 400)
	check(l._gun_art.rotation < level_tilt - 0.3, "the gun tilts up at a hero above")
	l.queue_free()

	# The captain.
	check(fight.phase == 0, "the captain waits at the trigger")
	hero.global_position = Vector2(fight.trigger_x + 20.0, fight.floor_y)
	await frames(4)
	check(fight.phase == 1 and is_instance_valid(fight.captain), "crossing the line starts the fight")
	check(fight._walls.size() == 2 and fight.bar.visible, "arena closes and the boss bar shows")
	var moves := {}
	await until(func() -> bool:
		if fight.captain.current_move:
			moves[fight.captain.current_move.id] = true
		return moves.size() >= 3, 1500)
	check(moves.size() >= 3, "the captain mixes his moves (%s)" % ", ".join(moves.keys()))
	check(fight.captain.global_position.x > fight.arena_left - 20.0 and fight.captain.global_position.x < fight.arena_right + 20.0
		and absf(fight.captain.global_position.y - fight.floor_y) < 200.0, "he stays in the arena")

	# The party falls: all of it starts over.
	for h in Party.roster:
		Party.set_hp(h.id, 0)
	hero._enter(HeroController.State.DEAD)
	hero.died.emit()
	await frames(100)
	check(fight.phase == 0 and fight._walls.is_empty() and not fight.bar.visible, "falling resets the fight")
	await frames(20)
	check(hero.global_position.x < fight.trigger_x, "the hero is back before the arena")
	keep_safe()

	# Again, to the end.
	hero.global_position = Vector2(fight.trigger_x + 20.0, fight.floor_y)
	await frames(4)
	check(fight.phase == 1, "the fight starts again")
	fight.captain.hp = int(fight.captain.max_hp * 0.5)
	check(await until(func() -> bool: return fight.phase == 2, 600), "at half health he overclocks")
	check(fight._blades.size() == 2, "two samurai come over the edge")
	check(await until(func() -> bool: return is_instance_valid(fight.kuro), 400), "Kuro drops in")
	check(await until(func() -> bool:
		return fight._blades.any(func(b: Variant) -> bool: return not is_instance_valid(b) or b.state == Enemy.State.DEAD), 300), "Kuro takes one of them")
	check(await until(func() -> bool: return fight.shots_fired >= fight.lance_shots, 1200), "the rail-lance fires")
	check(await until(func() -> bool: return not fight._lance_model.visible, 3600), "Volt burns out the rail-lance, in a scene of their own")
	check(await until(func() -> bool: return not StoryScene.showing, 3600), "and the fight goes on")
	await frames(2)
	check(fight.captain.state == Enemy.State.STAGGER, "which staggers the captain")
	fight.captain.take_hit(hit(9999, true, hero))
	check(fight.phase == 3, "beating the captain ends the fight")
	await frames(170)
	check(fight._walls.is_empty() and not fight.bar.visible, "the arena opens")
	check(is_instance_valid(fight.captain), "the captain is down, not gone")

	print("%d failure(s)" % failures.size())
	Sfx.stop_all()
	await frames(5)
	get_tree().quit(1 if failures.size() > 0 else 0)
