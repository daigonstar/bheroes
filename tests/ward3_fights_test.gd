extends Node
## Headless test of Ward-3's fights: the containment units' canisters, the
## Containment Warden, and Chrono from start to finish: what each of his moves
## does and how it's answered, the pockets at 65%, the mark he comes back to,
## the time rift, a restart after the party falls, and the way to the relay.
## Run:  godot --headless --path . --fixed-fps 60 res://tests/ward3_fights_test.tscn

var failures: Array[String] = []
var level: Ward3Level
var hero: HeroController
var fight: ChronoFight


func _ready() -> void:
	StoryScene.openings = false
	HeroController.crits = false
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


## Wait until cond() is true. False after `limit` frames.
func until(cond: Callable, limit: int, safe := true) -> bool:
	for i in limit:
		if safe:
			keep_safe()
		await get_tree().physics_frame
		if cond.call():
			return true
	return false


func spawn(id: String, at: Vector2) -> Enemy:
	var e := (load("res://scenes/enemies/%s.tscn" % id) as PackedScene).instantiate() as Enemy
	e.position = at
	level.add_child(e)
	return e


## The meeting itself is played by boss_entrances_test.
func enter() -> void:
	fight.introduced = true
	hero.global_position = Vector2(fight.trigger_x + 20.0, fight.floor_y)
	hero.velocity = Vector2.ZERO
	await frames(4)
	await until(func() -> bool: return is_instance_valid(fight.chrono) and not fight.chrono.frozen, 400)


## Chrono standing about, with nothing coming.
func calm() -> void:
	var him := fight.chrono
	him._queue.clear()
	him.current_move = null
	him.weak_left = 0.0
	him.echo = Vector2.INF
	him.state = Enemy.State.IDLE
	him._cooldown = 99.0
	him.velocity = Vector2.ZERO
	him.global_position = Vector2((fight.arena_left + fight.arena_right) / 2.0, fight.floor_y)
	for shot in get_tree().get_nodes_in_group(&"time_rift"):
		shot.free()
	await frames(2)


func stand(dx: float) -> void:
	hero.global_position = fight.chrono.global_position + Vector2(dx, 0)
	hero.velocity = Vector2.ZERO
	await frames(3)


func _run() -> void:
	print("Ward-3 fights test")
	Party.reset()
	level = load("res://scenes/levels/ward3.tscn").instantiate()
	for path in ["Enemies", "Stage/Ambushes", "Stage/Story", "Stage/Hazards"]:
		level.get_node(path).free()
	for pocket in level.find_children("Pocket*", "StasisPocket", true, false):
		pocket.holds = [] as Array[NodePath]
	add_child(level)
	hero = level.hero
	hero.input = ScriptedInput.new()
	fight = level.boss as ChronoFight
	await frames(10)
	await _unit()
	await _warden()
	await _chrono()
	print("%d failure(s)" % failures.size())
	Sfx.stop_all()
	await frames(5)
	get_tree().quit(1 if failures.size() > 0 else 0)


func _unit() -> void:
	hero.global_position = Vector2(400, 0)
	var unit := spawn("containment_unit", Vector2(560, 0)) as ContainmentUnit
	check(await until(func() -> bool: return get_tree().root.find_children("*", "SlowField", true, false).size() > 0, 900), "a containment unit's canister leaves a field")
	var field: SlowField = get_tree().root.find_children("*", "SlowField", true, false)[0]
	hero.global_position = field.global_position
	check(await until(func() -> bool:
		hero._invulnerable = 0.0
		return hero.is_slowed(), 60, false), "standing in it slows you")
	unit.free()
	keep_safe()
	await frames(5)


func _warden() -> void:
	hero.global_position = Vector2(300, 0)
	var warden := spawn("containment_warden", Vector2(560, 0)) as ContainmentWarden
	await frames(10)
	var moves := {}
	await until(func() -> bool:
		if warden.current_move:
			moves[warden.current_move.id] = true
		return moves.size() >= 3, 2400)
	check(moves.size() >= 3, "the Warden mixes moves (%s)" % ", ".join(moves.keys()))
	warden.hp = int(warden.max_hp * 0.45)
	check(await until(func() -> bool: return warden.turned, 900), "and has a second half")
	warden.free()
	keep_safe()
	await frames(5)


func _chrono() -> void:
	check(fight.phase == 0 and fight.chrono == null, "the square is empty")
	await enter()
	check(fight.phase == 1 and fight.bar.visible, "walking in brings Chrono")
	var him := fight.chrono
	var moves := {}
	await until(func() -> bool:
		if him.current_move:
			moves[him.current_move.id] = true
		# Close, halfway and far in turns, four seconds each, because he picks by
		# distance. Always on the side with room.
		var away: float = [40.0, 160.0, 280.0][(Engine.get_physics_frames() / 240) % 3]
		var side := 1.0 if him.global_position.x < (fight.arena_left + fight.arena_right) / 2.0 else -1.0
		hero.global_position.x = him.global_position.x + away * side
		return moves.size() >= 5, 3000)
	check(moves.size() >= 5, "he mixes moves (%s)" % ", ".join(moves.keys()))
	check(him.global_position.x > fight.arena_left and him.global_position.x < fight.arena_right, "and never leaves the square")

	# Everything of his is emerald, except the flash that says "this goes through a guard".
	var violet := false
	for p in him.get_property_list():
		if him.get(p.name) is EnemyMove:
			var move: EnemyMove = him.get(p.name)
			violet = violet or (not move.unblockable and not him.move_color(move).is_equal_approx(StasisPocket.EMERALD))
	check(not violet, "nothing Chrono does is any colour but emerald")

	# Blink: behind you, in front of you, never into a wall.
	await calm()
	await stand(-200.0)
	hero.facing = 1
	him.start_move(him._blink)
	check(await until(func() -> bool: return absf(him.global_position.x - hero.global_position.x) < 60.0, 60), "he blinks to your side")

	# 65%: the pockets.
	await calm()
	him._cooldown = 0.0
	him.hp = int(him.max_hp * 0.64)
	check(await until(func() -> bool: return fight.pockets.size() == 2, 400), "at 65%% two pockets open (%d)" % fight.pockets.size())
	check(fight.phase == 2 and him.turned, "the second half begins")

	# The mark.
	await calm()
	him._leave_mark()
	var mark := him.echo
	him.global_position.x += 180.0
	check(await until(func() -> bool: return him.weak_left > 0.0, 400), "he comes back to his mark, wide open")
	check(absf(him.position.x - mark.x) < 40.0, "exactly there")

	# Player rewind (Time Leash): marks hero's spot, slows them, then rewinds them back.
	await calm()
	await stand(-140.0)
	var leash_spot := hero.global_position
	him.start_move(him._leash)
	check(await until(func() -> bool: return him.has_hero_mark(), 80), "he marks the player's position")
	check(hero.is_slowed(), "marking the player slows them")
	hero.global_position.x = clampf(leash_spot.x + 220.0, fight.arena_left + 40.0, fight.arena_right - 40.0)
	hero._invulnerable = 0.0
	check(await until(func() -> bool:
		him._cooldown = 5.0
		return not him.has_hero_mark(), 320, false), "the player mark runs out")
	check(absf(hero.global_position.x - leash_spot.x) < 16.0, "and rewinds the player back to the marked spot")

	# Dodge-rolling at the snap slips the rewind.
	await calm()
	await stand(-140.0)
	var slip_spot := hero.global_position
	him._mark_hero()
	var far_x := clampf(slip_spot.x + 220.0, fight.arena_left + 40.0, fight.arena_right - 40.0)
	hero.global_position.x = far_x
	him._hero_echo_left = 0.08
	(hero.input as ScriptedInput).tap(&"dodge")
	check(await until(func() -> bool:
		him._cooldown = 5.0
		return not him.has_hero_mark(), 40, false), "the rewind fires during a dodge")
	check(absf(hero.global_position.x - slip_spot.x) > 100.0, "dodge-rolling slips the rewind")

	# Staggering Chrono breaks an active player mark.
	await calm()
	him._mark_hero()
	check(him.has_hero_mark(), "player mark is active before stagger")
	him.stagger(0.6)
	check(not him.has_hero_mark(), "staggering Chrono breaks the player mark")

	# The rift: on the ground it slows you, in the air it goes by.
	await calm()
	await stand(-120.0)
	him.start_move(him._time_rift)
	check(await until(func() -> bool:
		if get_tree().get_nodes_in_group(&"time_rift").size() > 0:
			hero._invulnerable = 0.0
		return hero.is_slowed(), 260, false), "the time rift slows whoever stands there")
	check(await until(func() -> bool: return him.weak_left > 0.0, 260), "and leaves him open")
	await until(func() -> bool: return not hero.is_slowed(), 400)
	await calm()
	await stand(-120.0)
	him.start_move(him._time_rift)
	var slowed := false
	for i in 260:
		await get_tree().physics_frame
		for ring: Node2D in get_tree().get_nodes_in_group(&"time_rift"):
			if absf(ring.global_position.x - hero.global_position.x) < 60.0:
				hero.global_position.y = fight.floor_y - 60.0
				hero.velocity = Vector2.ZERO
		hero._invulnerable = 0.0
		slowed = slowed or hero.is_slowed()
	check(not slowed, "a jump clears it")

	# The party falls: back to the second half.
	for h in Party.roster:
		Party.set_hp(h.id, 0)
	hero._invulnerable = 0.0
	hero.take_hit(hit(99999, -1))
	check(await until(func() -> bool: return fight.phase == 0, 500, false), "the party falling resets the fight")
	check(fight.chrono == null and fight.pockets.is_empty(), "and clears the square")
	keep_safe()
	await frames(60)
	check(hero.global_position.x < fight.trigger_x, "the hero is back before the square")
	await enter()
	him = fight.chrono
	check(him.hp <= int(him.max_hp * 0.65) and him.hp > int(him.max_hp * 0.5), "it starts from where the pockets open (%d of %d)" % [him.hp, him.max_hp])

	# Beaten, not killed.
	await calm()
	him.hp = 1
	him.take_hit(hit(9999))
	check(await until(func() -> bool: return fight.phase == 3, 200), "he goes down")
	check(await until(func() -> bool: return fight._walls.is_empty(), 900), "the square opens")
	hero.global_position = level.get_node("Relay").global_position
	hero.velocity = Vector2.ZERO
	await frames(60)
	check(level.get_node("UI/ClearPanel").visible, "the relay ends the chapter")
