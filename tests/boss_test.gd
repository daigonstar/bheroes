extends Node
## Headless test of the Archon Escort boss in Cinder Ward: the arena closes,
## the van arrives and drops troopers, its projector's dome only falls to an
## Aegis-breaking hit or a ram, Sakura cuts the turret at half health, the van
## crashes into the wreck, the Escort Sergeant fights (Aegis, overcharge), and
## beating him opens the arena. Dying resets the fight. Run:
##   godot --headless --path . res://tests/boss_test.tscn

var failures: Array[String] = []
var level: CinderWardLevel
var hero: HeroController
var boss: ArchonEscort
var input := ScriptedInput.new()


func _ready() -> void:
	StoryScene.openings = false
	Party.join(&"sakura")
	# These would hold the hero still in the middle of the test.
	Party.mark(&"cinder_tunnel_talk")
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func hit(damage: int, breaks := false, from_facing := 1) -> HitInfo:
	var h := HitInfo.new()
	h.damage = damage
	h.facing = from_facing
	h.knockback = Vector2(80 * from_facing, -40)
	h.hitstun = 0.3
	h.breaks_aegis = breaks
	return h


func keep_hero_safe() -> void:
	Party.restore_hp()
	hero.hp = Party.get_hp(hero.hero.id)
	hero._invulnerable = 5.0


func _run() -> void:
	level = load("res://scenes/levels/cinder_ward.tscn").instantiate()
	add_child(level)
	hero = level.hero
	hero.input = input
	boss = level.boss
	boss.introduced = true  # the entrance has its own test (boss_entrances_test)
	level.get_node("Enemies").queue_free()
	await frames(10)
	print("Archon Escort boss test")

	var wreck: SolidBlock = level.get_node("Level/VanWreck")
	check(wreck.collision_layer == 0, "the wreck's collider is off before the fight")
	check(boss.phase == 0, "boss waits at the trigger")

	# Walk into the arena.
	hero.global_position = Vector2(boss.trigger_x + 20.0, boss.floor_y)
	await frames(3)
	check(boss.phase == 1 and is_instance_valid(boss.van), "passing the trigger starts the fight")
	check(boss._walls.size() == 2 and level.camera.limit_right <= int(boss.arena_right + 16.0), "arena walls close and the camera locks")
	check(boss.bar.visible, "boss bar shows")
	check(level.get_node("Set3D").find_child("BossVan", true, false) != null, "the 3D van model is in the set")
	var van := boss.van
	for i in 300:
		keep_hero_safe()
		await get_tree().physics_frame
		if van.mode == MagVan.Mode.CRUISE:
			break
	check(van.mode == MagVan.Mode.CRUISE, "van arrives and starts cruising")
	await frames(2)
	check(get_tree().get_nodes_in_group(&"boss_trooper").size() == 2, "van drops two troopers")
	check(is_instance_valid(van._turret) and is_instance_valid(van._barrel), "the turret is its own 3D piece with a barrel")
	var yaw0: float = van._turret.global_rotation.y
	var hx := hero.global_position.x
	hero.global_position.x = van.global_position.x + (van.global_position.x - hx)
	await frames(30)
	check(absf(van._turret.global_rotation.y - yaw0) > 0.5, "the turret swivels to follow the hero")
	hero.global_position.x = hx
	for t in get_tree().get_nodes_in_group(&"boss_trooper"):
		t.queue_free()

	# Real moves: land on the roof and Flame Dash the projector's dome.
	van.set_physics_process(false)
	van.field_up = true
	hero.global_position = van.global_position + Vector2(-van.dir * 60.0, -130.0)
	hero.velocity = Vector2.ZERO
	var on_roof := false
	for i in 90:
		keep_hero_safe()
		await get_tree().physics_frame
		if hero.is_on_floor():
			on_roof = absf(hero.global_position.y - (boss.floor_y - MagVan.HEIGHT + 4.0)) < 3.0
			break
	check(on_roof, "hero can stand on the van's roof (y %.0f)" % hero.global_position.y)
	hero.facing = van.dir
	input.axis = van.dir
	await frames(2)
	input.axis = 0.0
	input.tap(&"dash")
	await frames(20)
	check(not van.field_up, "Flame Dash on the roof breaks the projector's dome")
	for i in 300:
		await get_tree().physics_frame
		if hero.state == HeroController.State.MOVE and not GameFeel.is_frozen():
			break
	var proj_x := van.global_position.x + van._projector_local().x
	hero.global_position.x = proj_x - van.dir * 20.0
	hero.facing = van.dir
	await frames(3)
	input.tap(&"attack_light")
	await frames(20)
	check(van.projector_hp < van.projector_max, "then the hero's blade hits the projector (%d)" % van.projector_hp)
	# The shield's hitbox is the dome you see, and the bare projector once it's down.
	await _dome_hitbox_checks(van)
	# A grav truck: it floats on lit pods and bobs.
	var heights := {}
	van.set_physics_process(true)
	for i in 40:
		keep_hero_safe()
		await get_tree().physics_frame
		heights[snappedf(van.model.position.y, 0.001)] = true
	van.set_physics_process(false)
	check(heights.size() > 5, "the grav truck bobs on its pods (%d heights)" % heights.size())
	check(van.grav_power() > 0.0 and van._grav_light.energy > 0.2, "its grav pods light the floor")
	check(van.pod_xs().size() == 2 and absf(van.pod_xs()[0]) < MagVan.LENGTH / 2.0, "the pods sit under the body")
	van.projector_hp = van.projector_max
	van.set_physics_process(true)
	hero.global_position = Vector2(boss.arena_left + 40.0, boss.floor_y)
	await frames(5)

	# The dome.
	van.field_up = true
	var hp0 := van.projector_hp
	van.take_hit(hit(10))
	check(van.projector_hp == hp0, "the Aegis dome stops a plain hit")
	van.take_hit(hit(8, true))
	check(not van.field_up, "Flame Dash (an Aegis-breaking hit) drops the dome")
	van.take_hit(hit(30))
	check(van.projector_hp == hp0 - 30, "the bare projector takes damage")
	van.take_hit(hit(100))
	var cut := false
	for i in 400:
		keep_hero_safe()
		await get_tree().physics_frame
		if not van.turret_alive:
			cut = true
			break
	check(cut, "at half health Sakura's Wave cuts the turret")
	check(not is_instance_valid(van._barrel), "the cut barrel leaves the turret")
	var falling := false
	for n in level.get_node("Set3D").find_children("*", "RigidBody3D", true, false):
		if n.name.begins_with("TurretBarrel"):
			falling = true
	check(falling, "the barrel falls as a Jolt rigid body")

	# Rams: the van revs, charges, and its dome is down while it's stunned.
	van.field_up = true
	van._enter(MagVan.Mode.REV)
	var rammed := false
	for i in 400:
		keep_hero_safe()
		await get_tree().physics_frame
		if van.mode == MagVan.Mode.STUNNED:
			rammed = true
			break
	check(rammed and not van.field_up, "a ram ends against the buffer with the dome down")

	# Destroy the projector: phase 2.
	van.take_hit(hit(999))
	check(boss.phase == 2, "destroying the projector ends phase 1")
	check(boss.part == ArchonEscort.Part.SERGEANT, "from here a defeat comes back to the sergeant")
	var bodies := 0
	for i in 150:
		keep_hero_safe()
		await get_tree().physics_frame
		bodies = maxi(bodies, level.get_node("Set3D").find_children("*", "RigidBody3D", false, false).size())
		if is_instance_valid(boss.sergeant):
			break
	check(bodies >= 10, "the van sheds 3D debris (%d rigid bodies)" % bodies)
	check(ProjectSettings.get_setting("physics/3d/physics_engine") == "Jolt Physics", "3D physics runs on Jolt")
	check(is_equal_approx(van.global_position.x, boss.wreck_center_x), "the van crashes into its wreck position")
	check(van.body_model != null and van.body_model.scene_file_path == MagVan.WRECK_SCENE.resource_path and van.grav_power() == 0.0,
		"the wreck sits on dead, grounded grav pods")
	check(is_instance_valid(boss.sergeant), "the Escort Sergeant kicks out of the van")
	await frames(3)
	check(wreck.collision_layer == 0 and van.model.position.z <= -van.wreck_depth + 0.01, "the wreck is out of the way, back against the wall")
	var sgt := boss.sergeant
	await until_free(boss)

	# Sergeant: front Aegis, stagger on a break, overcharge below 45%.
	sgt.face(hero)
	var shp := sgt.hp
	var from := -sgt.facing
	sgt.take_hit(hit(10, false, from))
	check(sgt.hp == shp, "his Aegis wall soaks a frontal hit")
	sgt.take_hit(hit(12, true, from))
	check(sgt.aegis_up(), "one heavy only cracks it")
	sgt.take_hit(hit(12, true, from))
	check(sgt.state == Enemy.State.STAGGER and sgt.hp <= shp, "the second breaks it into a long stagger")
	sgt.hp = int(sgt.max_hp * 0.4)
	var over := false
	for i in 300:
		keep_hero_safe()
		await get_tree().physics_frame
		if sgt.overcharge:
			over = true
			break
	check(over, "below 45% he overcharges")
	var moves := {}
	for i in 600:
		keep_hero_safe()
		hero.global_position.x = sgt.global_position.x - 40.0 - 120.0 * float(i / 200)
		await get_tree().physics_frame
		if sgt.current_move:
			moves[sgt.current_move.id] = true
	print("    moves seen: ", moves.keys())
	check(moves.size() >= 3, "he mixes his moves (%d seen)" % moves.size())
	sgt.take_hit(hit(9999, false, sgt.facing))
	check(boss.phase == 3, "beating the sergeant wins the fight")
	await frames(200)
	check(boss._walls.is_empty() and not boss.bar.visible, "the arena opens again")

	check(boss.part == ArchonEscort.Part.VAN, "and the next time it starts from the beginning")

	# After a defeat it picks up at the sergeant; the van is already a wreck.
	boss.reset_fight()
	boss.reach(ArchonEscort.Part.SERGEANT, 1.0)
	hero.global_position = Vector2(boss.arena_left - 40.0, boss.floor_y)
	await frames(5)
	hero.global_position = Vector2(boss.trigger_x + 20.0, boss.floor_y)
	await frames(5)
	check(boss.phase == 2 and is_instance_valid(boss.sergeant) and boss.van.mode == MagVan.Mode.WRECK, "a retry starts at the part you got to")

	# A second run where the hero falls mid-fight resets it.
	boss.reset_fight()
	boss._forget()
	hero.global_position = Vector2(boss.arena_left - 40.0, boss.floor_y)
	await frames(10)
	hero.global_position = Vector2(boss.trigger_x + 20.0, boss.floor_y)
	await frames(5)
	check(boss.phase == 1, "fight starts again")
	hero._invulnerable = 0.0
	# The whole party must be down for the checkpoint (a bench hero would
	# otherwise take over). Everyone but the lead is already out.
	for h in Party.roster:
		if h != hero.hero:
			Party.set_hp(h.id, 0)
	Party.set_hp(hero.hero.id, 1)
	hero.hp = 1
	hero.take_hit(hit(50))
	await frames(200)
	check(boss.phase == 0 and not is_instance_valid(boss.van) and boss._walls.is_empty(), "dying resets the fight")
	check(hero.global_position.x < boss.trigger_x, "hero respawns before the arena (%.0f)" % hero.global_position.x)

	# The hero and the sergeant fall in the same moment: the win still counts.
	hero.global_position = Vector2(boss.trigger_x + 20.0, boss.floor_y)
	await frames(200)
	boss.van.take_hit(hit(999, true))
	boss.van.take_hit(hit(999))
	hero._invulnerable = 99.0
	await frames(150)
	check(boss.phase == 2 and is_instance_valid(boss.sergeant), "third fight reaches the sergeant")
	for h in Party.roster:
		if h != hero.hero:
			Party.set_hp(h.id, 0)
	hero._invulnerable = 0.0
	hero._enter(HeroController.State.MOVE)
	hero.take_hit(hit(9999))
	boss.sergeant.take_hit(hit(9999, true))
	boss.sergeant.take_hit(hit(9999, true))
	boss.sergeant.take_hit(hit(9999))
	check(boss.phase == 3 and hero.state == HeroController.State.DEAD, "both go down together")
	await frames(260)
	check(boss.phase == 3 and boss._walls.is_empty(), "the boss stays beaten and the arena opens")
	check(hero.state != HeroController.State.DEAD, "the hero is back at the checkpoint")

	print("%d failure(s)" % failures.size())
	get_tree().quit(1 if failures.size() > 0 else 0)


## Until the sergeant's name has been and gone and he moves.
func until_free(fight: ArchonEscort) -> void:
	for i in 200:
		keep_hero_safe()
		await get_tree().physics_frame
		if not fight.sergeant.frozen:
			return


func _hits_shield(van: MagVan, at: Vector2) -> bool:
	var rect := Rect2(at - Vector2(2, 2), Vector2(4, 4))
	return Combat.query(van.get_world_2d(), rect, Combat.LAYER_ENEMY_HURTBOX).has(van._hurtbox)


func _dome_hitbox_checks(van: MagVan) -> void:
	var base := van.global_position + van._projector_local()
	van.field_up = true
	await frames(2)
	var shape: Shape2D = van._hurt_shape.shape
	check(shape is ConvexPolygonShape2D and (shape as ConvexPolygonShape2D).points == MagVan.dome_polygon(),
		"the dome's hurtbox is the drawn dome outline")
	var r := MagVan.DOME_RADIUS
	check(_hits_shield(van, base + Vector2(0, -r + 4)), "a hit at the top of the dome lands on it")
	check(_hits_shield(van, base + Vector2(r - 6, -6)) and _hits_shield(van, base + Vector2(-r + 6, -6)),
		"hits at both feet of the dome land on it")
	check(_hits_shield(van, base + Vector2(r * 0.6, -r * 0.6)), "a hit on the dome's shoulder lands on it")
	check(not _hits_shield(van, base + Vector2(0, -r - 8)), "a swing above the dome misses it")
	check(not _hits_shield(van, base + Vector2(0, 12)), "a hit on the truck's side below the roof doesn't count as the dome")
	check(not _hits_shield(van, base + Vector2(r * 0.85, -r * 0.85)), "the corner outside the curve misses (it's a dome, not a box)")
	var gem_top := base + Vector2(0, -MagVan.PROJECTOR_SIZE.y)
	check(Geometry2D.is_point_in_polygon(gem_top - base + Vector2(0, 2), MagVan.dome_polygon()),
		"the projector sits wholly inside its dome")
	van.field_up = false
	await frames(2)
	check(van._hurt_shape.shape is RectangleShape2D, "with the dome down the hurtbox shrinks to the projector")
	check(_hits_shield(van, base + Vector2(0, -MagVan.PROJECTOR_SIZE.y / 2.0)), "the bare projector can be hit")
	check(not _hits_shield(van, base + Vector2(r - 6, -6)), "the empty space where the dome was no longer counts")
