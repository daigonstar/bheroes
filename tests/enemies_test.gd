extends Node
## Headless test of the Cinder Ward roster in the test room: the trooper's
## Aegis and rifle, the riot trooper's shield wall, the drone's dive, the
## bruiser's armour and unblockable grab, and the Hollows. Run:
##   godot --headless --path . res://tests/enemies_test.tscn

var failures: Array[String] = []
var room: Node
var hero: HeroController
var input := ScriptedInput.new()
var floor_y := 0.0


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


func hit(damage: int, from_facing: int, breaks := false, launches := false) -> HitInfo:
	var h := HitInfo.new()
	h.damage = damage
	h.facing = from_facing
	h.knockback = Vector2(100 * from_facing, -40)
	h.hitstun = 0.3
	h.breaks_aegis = breaks
	h.launches = launches
	return h


func spawn(path: String, at: Vector2) -> Node:
	var e: Node2D = load(path).instantiate()
	e.position = at
	room.add_child(e)
	return e


func heal_hero() -> void:
	Party.restore_hp()
	hero.hp = Party.get_hp(hero.hero.id)


func _run() -> void:
	room = load("res://scenes/rooms/test_room.tscn").instantiate()
	add_child(room)
	hero = room.get_node("Hero")
	hero.input = input
	for t in room.get_tree().get_nodes_in_group(&"enemy"):
		t.queue_free()
	await frames(20)
	floor_y = hero.global_position.y
	var hx := hero.global_position.x
	print("Cinder Ward enemies test")

	# Trooper: Aegis snaps on up close, glances light hits, shatters on heavy.
	var tr: Trooper = spawn("res://scenes/enemies/trooper.tscn", Vector2(hx + 40, floor_y))
	tr.aegis_max = 24
	tr.aegis_hp = 24
	tr.attack_cooldown = 99.0
	tr._cooldown = 99.0
	await frames(10)
	check(tr.aegis_up(), "trooper's Aegis snaps on when the hero is close")
	tr.facing = -1
	tr.take_hit(hit(8, 1))
	check(tr.hp == tr.max_hp and tr.aegis_hp == 16, "a light hit glances off the Aegis (aegis %d)" % tr.aegis_hp)
	tr.take_hit(hit(10, 1, true))
	check(tr.aegis_hp == 0 and tr.state == Enemy.State.STAGGER and tr.hp < tr.max_hp, "a heavy shatters it and staggers the trooper")
	tr.queue_free()
	await frames(2)

	# Rifle trooper fires from range.
	heal_hero()
	var rifle: Trooper = spawn("res://scenes/enemies/trooper.tscn", Vector2(hx + 180, floor_y))
	rifle.rifle = true
	rifle.sight_range = 300.0
	var hp0 := hero.hp
	var shot := false
	for i in 150:
		await get_tree().physics_frame
		if room.get_children().any(func(c: Node) -> bool: return c is Bolt):
			shot = true
		if hero.hp < hp0:
			break
	check(shot, "rifle trooper fires pulse bolts")
	check(hero.hp < hp0, "a bolt hits the hero (%d -> %d)" % [hp0, hero.hp])
	rifle.queue_free()
	await frames(30)

	# Guard blocks a bolt.
	heal_hero()
	input.press(&"guard")
	hero.facing = 1
	await frames(3)
	hp0 = hero.hp
	var b := Bolt.fire(room, hero.global_position + Vector2(60, -30), Vector2(-200, 0), {"damage": 6})
	check(b.get_children().any(func(c: Node) -> bool: return c is PointLight2D), "a bolt carries its own light")
	await frames(30)
	check(hero.hp == hp0 and not is_instance_valid(b), "guard blocks a pulse bolt")
	input.release(&"guard")
	await frames(10)

	# Riot trooper: wall in front, open from behind, heavy breaks it.
	var riot: RiotTrooper = spawn("res://scenes/enemies/riot_trooper.tscn", Vector2(hx + 70, floor_y))
	riot._cooldown = 99.0
	await frames(10)
	riot.facing = -1
	riot.take_hit(hit(12, 1))
	check(riot.hp == riot.max_hp, "riot shield stops a frontal hit")
	riot.take_hit(hit(12, -1))
	check(riot.hp == riot.max_hp - 12, "a hit from behind gets through (%d)" % riot.hp)
	# The wall is judged by where the attacker is, not which way they face.
	var attacker := Node2D.new()
	room.add_child(attacker)
	var cross := hit(10, 1)
	cross.source = attacker
	attacker.global_position = riot.global_position + Vector2(24, -70)
	riot.facing = -1
	var hp_cross := riot.hp
	riot.take_hit(cross)
	check(riot.hp == hp_cross - 10, "a cross-up from above and behind gets past the wall while facing forward (%d)" % riot.hp)
	var front_hit := hit(10, -1)
	front_hit.source = attacker
	attacker.global_position = riot.global_position + Vector2(-20, 0)
	var aegis0 := riot.aegis_hp
	riot.facing = -1
	riot.take_hit(front_hit)
	check(riot.hp == hp_cross - 10 and riot.aegis_hp < aegis0, "a swing from in front still meets the wall, whichever way it faces")
	attacker.queue_free()
	riot.aegis_hp = riot.aegis_max
	riot.state = Enemy.State.IDLE
	riot.facing = -1
	riot.take_hit(hit(14, 1, true))
	check(riot.state == Enemy.State.STAGGER and riot._stagger_time >= 1.5, "a heavy breaks the wall into a long stagger")
	riot.queue_free()
	await frames(2)

	# Drone: hovers above the floor, shoots, dives when hit and survives.
	heal_hero()
	var drone: CombatDrone = spawn("res://scenes/enemies/combat_drone.tscn", Vector2(hx + 120, floor_y - 90))
	await frames(60)
	check(drone.global_position.y < floor_y - 40.0, "drone hovers (%.0f above the floor)" % (floor_y - drone.global_position.y))
	drone.take_hit(hit(6, 1))
	var dived := false
	for i in 90:
		await get_tree().physics_frame
		if drone.current_move and drone.current_move.id == &"dive" and drone.state == Enemy.State.ATTACK:
			dived = true
			break
	check(dived, "hit drone dives at the hero")
	await frames(80)
	check(drone.global_position.y > floor_y - 30.0, "it crashes to the ground after the dive")
	drone.take_hit(hit(30, 1))
	check(drone.state == Enemy.State.DEAD, "drone can be finished")
	await frames(10)

	# A drone killed in the air: its drop falls to where the hero can reach it.
	var high: CombatDrone = spawn("res://scenes/enemies/combat_drone.tscn", Vector2(hx + 60, floor_y - 140))
	high.drop_item = &"kindred_ring"
	high.take_hit(hit(999, 1))
	await frames(60)
	var drop: ItemPickup
	for p in room.find_children("*", "Area2D", true, false):
		if p is ItemPickup and p.item_id == &"kindred_ring":
			drop = p
	check(drop != null and absf(drop.global_position.y - floor_y) < 4.0, "a flying enemy's drop lands on the ground")
	if drop:
		drop.queue_free()

	# Bruiser: shrugs off light hits, its grab goes through guard.
	heal_hero()
	hero.global_position = Vector2(hx, floor_y)
	var br: Bruiser = spawn("res://scenes/enemies/bruiser.tscn", Vector2(hx + 48, floor_y))
	br._cooldown = 99.0
	await frames(10)
	br.take_hit(hit(8, 1))
	check(br.state != Enemy.State.HURT and br.hp == br.max_hp - 8, "bruiser takes damage without flinching")
	br.take_hit(hit(10, 1, false, true))
	check(br.state != Enemy.State.LAUNCHED, "bruiser can't be launched")
	await frames(10)
	hero.facing = 1
	input.press(&"guard")
	await frames(3)
	hp0 = hero.hp
	br.face(hero)
	br.start_move(br._grab)
	await frames(60)
	check(hero.hp < hp0, "the grab goes through guard (%d -> %d)" % [hp0, hero.hp])
	input.release(&"guard")
	await frames(40)
	heal_hero()
	hero.global_position = Vector2(hx, floor_y)
	hero.facing = 1
	br.global_position = Vector2(hx + 60, floor_y)
	br.face(hero)
	br.start_move(br._slam)
	var waves := 0
	for i in 60:
		await get_tree().physics_frame
		waves = maxi(waves, room.get_children().filter(func(c: Node) -> bool: return c is Bolt and c.ground).size())
	check(waves == 2, "ground slam sends a shockwave each way")
	br.queue_free()
	await frames(5)

	# Hollows: part of the scenery, can't be hit, speak when you're close.
	var hol: Hollow = spawn("res://scenes/enemies/hollow.tscn", Vector2(hero.global_position.x + 30, floor_y))
	var seen := 0.0
	for i in 300:
		await get_tree().physics_frame
		seen = maxf(seen, hol.label.modulate.a)
	check(not hol.is_in_group(&"enemy") and hol.find_children("*", "Hurtbox").is_empty(), "Hollows can't be hurt")
	check(seen > 0.8, "a Hollow repeats its line when the hero is near")

	print("%d failure(s)" % failures.size())
	get_tree().quit(1 if failures.size() > 0 else 0)
