extends Node
## Headless test for the secrets only some heroes can reach
## (docs/dev/hero-secrets.md): every file in data/gates has one gate in its
## ward, the wrong hero can't open it and the right one can, both ways through
## work, every hidden room can be climbed, and every Echo Shard can be found.
##
## Nobody playable has Kuro's or Volt's moves yet, so the test lends them to
## Renji while it opens those gates.
## Run:  godot --headless --path . --fixed-fps 60 res://tests/hero_secrets_test.tscn

const WARDS := ["cinder_ward", "ward7", "flooded_metro", "dock19", "city_centre", "ward3"]
const LENT: Array[StringName] = [&"smoke_vanish", &"plasma_beam"]
## Star paths: where to stand, which way to jump, the height to land at.
const STARS := {
	"cinder_ward": [[Vector2(18975, -726), 1, -780], [Vector2(19120, -780), 1, -834], [Vector2(19215, -834), -1, -888], [Vector2(19080, -888), -1, -942]],
	"ward7": [[Vector2(2700, -54), 1, -108], [Vector2(2840, -108), 1, -162], [Vector2(2925, -162), -1, -216], [Vector2(2790, -216), -1, -270]],
	"dock19": [[Vector2(1690, -150), 1, -204], [Vector2(1810, -204), 1, -258], [Vector2(1890, -258), -1, -312], [Vector2(1750, -312), -1, -366]],
	"city_centre": [[Vector2(1950, 17500), 1, 17446], [Vector2(2055, 17446), 1, 17392], [Vector2(2110, 17392), -1, 17338], [Vector2(2040, 17338), 1, 17284], [Vector2(2110, 17284), -1, 17230], [Vector2(2040, 17230), 1, 17176]],
	"ward3": [[Vector2(6140, 0), 1, -54], [Vector2(6285, -54), 1, -108], [Vector2(6435, -108), 1, -162], [Vector2(6595, -162), 1, -216], [Vector2(6755, -216), 1, -270]],
}

var failures: Array[String] = []
var level: CinderWardLevel
var hero: HeroController
var input := ScriptedInput.new()
var shards := {}  # collectable id -> how many are placed
var gates := {}  # gate id -> how many are placed


func _ready() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func lend(on: bool) -> void:
	var renji := Party.get_hero(&"renji")
	for move in LENT:
		if on and not renji.field_moves.has(move):
			renji.field_moves.append(move)
		elif not on:
			renji.field_moves.erase(move)


func hit(field_move: StringName) -> HitInfo:
	var info := HitInfo.new()
	info.damage = 10
	info.field_move = field_move
	return info


func open_ward(ward: String) -> void:
	level = load("res://scenes/levels/%s.tscn" % ward).instantiate()
	for path in ["Stage/Story", "Stage/Ambushes", "Stage/BossArena", "Stage/Hazards/SearchLights", "Enemies"]:
		if level.has_node(path):
			level.get_node(path).free()
	add_child(level)
	hero = level.hero
	hero.input = input
	input.axis = 0.0
	hero._invulnerable = 9999.0
	await frames(6)


func close_ward() -> void:
	level.free()
	await frames(2)


func be(hero_id: StringName) -> void:
	if Party.lead.id == hero_id:
		return
	Party.cycle_lead()
	await frames(30)
	check(Party.lead.id == hero_id, "%s leads" % hero_id)


func jump(start: Vector2, dir: float, land_y: float, what: String, twice := false) -> void:
	input.axis = 0.0
	hero.global_position = start
	hero.velocity = Vector2.ZERO
	await frames(8)
	for i in 120:  # still busy with the door
		if hero.state == HeroController.State.MOVE:
			break
		await frames(1)
	input.axis = 0.0 if twice else dir
	input.press(&"jump")
	if twice:
		await frames(18)
		input.release(&"jump")
		await frames(2)
		input.press(&"jump")
		input.axis = dir
	var landed := false
	for i in 150:
		await get_tree().physics_frame
		if i > 6 and hero.is_on_floor():
			landed = true
			break
	input.axis = 0.0
	input.release(&"jump")
	await frames(2)
	check(landed and absf(hero.global_position.y - land_y) < 3.0, "%s (landed at %.0f, %.0f)" % [what, hero.global_position.x, hero.global_position.y])


func _run() -> void:
	print("Hero secrets test")
	_files()
	for ward: String in WARDS:
		print(ward)
		Party.reset()
		Party.unlocked = [&"renji", &"sakura"]
		Party.set_pair([&"renji", &"sakura"])
		lend(false)
		await open_ward(ward)
		_count_placed()
		await _gates_hold(ward)
		await _stars(ward)
		lend(true)
		await _gates_open(ward)
		lend(false)
		await close_ward()
	for c: CollectableData in Party.collectables.values():
		if c.set_name == "Echo Shards":
			check(shards.get(c.id, 0) == 1, "'%s' is placed once" % c.title)
	for gate in HeroGateData.all():
		check(gates.get(gate.id, 0) == 1, "'%s' is placed once" % gate.title)
	await _wave_hits_the_plate()
	await _pen_lasers()
	_totals()
	_pause_menu()
	_saved()
	lend(false)
	Party.reset()
	print("%d failure(s)" % failures.size())
	Sfx.stop_all()
	await frames(5)
	get_tree().quit(1 if failures.size() else 0)


func _files() -> void:
	var needs := {}
	for gate in HeroGateData.all():
		check(gate.ward in WARDS and gate.title != "" and gate.hint != "", "data/gates/%s is filled in" % gate.id)
		needs[gate.needs] = true
	check(needs.size() == 3 and HeroGateData.all().size() == 13, "thirteen gates for three heroes")
	check(HeroGateData.all().all(func(g: HeroGateData) -> bool: return HeroGateData.possible(g.needs)) and not HeroGateData.possible(&"nobodys_move"), "every gate can be opened by somebody in the game")


func _count_placed() -> void:
	for node in level.find_children("*", "KeepsakePickup", true, false):
		var id: StringName = node.collectable_id
		if Party.get_collectable(id) and Party.get_collectable(id).set_name == "Echo Shards":
			shards[id] = shards.get(id, 0) + 1
	for node in level.find_children("*", "", true, false):
		if (node is HeroDoor or node is LaserGrid) and node.gate_id != &"":
			gates[node.gate_id] = gates.get(node.gate_id, 0) + 1
			check(HeroGateData.find(node.gate_id) != null and String(HeroGateData.find(node.gate_id).ward) == level.scene_file_path.get_file().get_basename(), "%s belongs to this ward" % node.name)


func hero_doors() -> Array[Node]:
	return level.find_children("*", "HeroDoor", true, false)


## With today's heroes: nothing opens except by the right move.
func _gates_hold(ward: String) -> void:
	for door: HeroDoor in hero_doors():
		var back := door.target_door()
		check(back != null and back.target_door() == door, "%s: the doors lead to each other" % door.name)
		hero.global_position = door.global_position
		level._enter_area(level.area_at(hero.global_position), hero.global_position)
		await frames(4)
		check(Party.has_mark(HeroGateData.seen_mark(door.gate_id)), "%s: standing there puts it in the log" % door.name)
		check(hero.is_on_floor(), "%s: stands on a floor" % door.name)
		check(not door.travel(hero) and not door.map_open(), "%s: stays shut for %s" % [door.name, Party.lead.display_name])
		if door.seal == "welded":
			check(not door.take_hit(hit(&"")) and not door.take_hit(hit(&"flame_dash")) and door.locked(), "%s: swords and fire glance off" % door.name)
	level._enter_area(null)
	check(Party.collectable_count(StringName(ward)).x == 0, "nothing found by just looking")


func _gates_open(ward: String) -> void:
	for door: HeroDoor in hero_doors():
		var gate := HeroGateData.find(door.gate_id)
		hero.global_position = door.global_position
		hero.velocity = Vector2.ZERO
		match door.seal:
			"welded":
				check(door.take_hit(hit(gate.needs)), "%s: the beam cuts it" % door.name)
			"shutter":
				var plate: HeroSwitch = level.find_children("*", "HeroSwitch", true, false)[0]
				check(not plate.take_hit(hit(&"")) and plate.take_hit(hit(gate.needs)), "%s: the plate takes the Wave only" % door.name)
		var room := door.target_door()
		check(door.travel(hero), "%s: the way in works" % door.name)
		check(door.map_open(), "%s: stays open" % door.name)
		await frames(20)
		check(not level.rain.emitting, "no rain indoors")
		check(level.side_area != null and level.side_area.title != "" and hero.is_on_floor(), "arrives in %s" % (level.side_area.title if level.side_area else "nowhere"))
		var base := Vector2(level.side_area.rect().position.x, room.global_position.y)
		if door.seal == "shutter":
			await be(&"renji")
			hero.global_position = base + Vector2(320, 0)
			await frames(6)
			input.press(&"jump")
			await frames(50)
			input.release(&"jump")
			check(hero.global_position.y > base.y - 100.0, "Renji can't climb the pigeonholes")
			await be(&"sakura")
			await jump(base + Vector2(330, 0), 0, base.y - 110.0, "Sakura: floor to shelf 1", true)
			await jump(base + Vector2(375, -110), 1, base.y - 220.0, "shelf 1 to 2", true)
			await jump(base + Vector2(435, -220), -1, base.y - 330.0, "shelf 2 to 3", true)
			await jump(base + Vector2(375, -330), 1, base.y - 440.0, "shelf 3 to 4", true)
			await be(&"renji")
		else:
			check(level.find_children("*Cache", "ItemPickup", true, false).size() > 0, "there's something to build with")
			await jump(base + Vector2(260, 0), 1, base.y - 48.0, "floor to the crate")
			await jump(base + Vector2(380, -48), 1, base.y - 102.0, "crate to the shelf")
		check(room.travel(hero), "the way back works")
		await frames(12)
		check(hero.global_position.distance_to(door.global_position) < 12.0, "comes out where it went in")
	level._enter_area(null)
	for node in level.find_children("*", "KeepsakePickup", true, false):
		Party.mark(node.collectable_id)
	var n := Party.collectable_count(StringName(ward))
	check(n.x == n.y or ward == "cinder_ward", "everything in the ward can be found (%d of %d)" % [n.x, n.y])


func _stars(ward: String) -> void:
	if not STARS.has(ward):
		return
	var stars := level.find_children("SecretStar*", "StarPlatform", true, false)
	check(stars.size() == STARS[ward].size() and stars.all(func(s: StarPlatform) -> bool: return s.collision_layer == 0), "the star path isn't there without Astral Sight")
	Party.mark(AstralSight.MARK)
	await frames(2)
	var n := 1
	for s: Array in STARS[ward]:
		await jump(s[0], s[1], s[2], "up to star %d" % n)
		n += 1


## The real thing, with real buttons: from the balcony, across the street.
func _wave_hits_the_plate() -> void:
	print("the plate on the Quiet Block")
	Party.reset()
	Party.unlocked = [&"renji", &"sakura"]
	Party.set_pair([&"renji", &"sakura"])
	await open_ward("cinder_ward")
	await be(&"sakura")
	hero.global_position = Vector2(15060, -162)
	hero.velocity = Vector2.ZERO
	await frames(10)
	input.axis = 1.0
	await frames(2)
	input.axis = 0.0
	input.tap(&"dash")
	await frames(80)
	check(Party.has_mark(HeroGateData.open_mark(&"cinder_loft")), "Sakura's Wave from the balcony opens the shutter")
	await close_ward()


func _pen_lasers() -> void:
	print("the sixth pen")
	Party.reset()
	await open_ward("ward7")
	var grid: LaserGrid = level.get_node("Stage/Hazards/PenLasers")
	for pass_through in [false, true]:
		lend(pass_through)
		hero.global_position = Vector2(7690, 40)
		hero.velocity = Vector2.ZERO
		await frames(8)
		input.axis = 1.0
		await frames(2)
		input.tap(&"dash")
		await frames(60)
		if pass_through:
			check(grid.map_open() and hero.global_position.x > 7744.0, "the right hero dashes through, and they go dark (x %.0f)" % hero.global_position.x)
		else:
			check(not grid.map_open() and hero.global_position.x < 7740.0, "a dash alone doesn't (x %.0f)" % hero.global_position.x)
		input.axis = 0.0
		await frames(10)
	lend(false)
	await close_ward()
	await open_ward("ward7")
	check(level.get_node("Stage/Hazards/PenLasers").map_open() and not level.get_node("Stage/Hazards/PenLasers").is_active(), "still dark on the next visit")
	await close_ward()


func _totals() -> void:
	Party.reset()
	lend(false)
	var all := Party.collectable_count(&"dock19").y
	# As if Kuro and Volt couldn't be played yet.
	var kept := {}
	for id: StringName in [&"kuro", &"volt"]:
		kept[id] = Party.get_hero(id).field_moves
		Party.get_hero(id).field_moves = [] as Array[StringName]
	check(Party.collectable_count(&"dock19").y == all - 2, "Kuro's and Volt's shards join the totals once somebody can reach them")
	Party.mark(&"echo_dock19_bonded")
	check(Party.collectable_count(&"dock19") == Vector2i(1, all - 1), "a found shard always counts")
	for id: StringName in kept:
		Party.get_hero(id).field_moves = kept[id]


func _pause_menu() -> void:
	Party.reset()
	var log := QuestLog.new()
	add_child(log)
	check(not log.rows().any(func(r: Dictionary) -> bool: return r.has("gates")), "the log doesn't list ways in nobody has met")
	Party.mark(HeroGateData.seen_mark(&"cinder_lockup"))
	var rows := log.rows().filter(func(r: Dictionary) -> bool: return r.has("gates"))
	check(rows.size() == 1 and rows[0].gates.size() == 1 and rows[0].gates[0].id == &"cinder_lockup", "it lists the one they've met")
	check(HeroGateData.opener(&"smoke_vanish") == null, "and nobody can open it yet")
	log.free()


func _saved() -> void:
	Party.reset()
	Party.mark(HeroGateData.open_mark(&"metro_vestry"))
	var data: Dictionary = JSON.parse_string(JSON.stringify(Party.save_state()))  # as the save file has it
	Party.reset()
	Party.load_state(data)
	check(Party.has_mark(HeroGateData.open_mark(&"metro_vestry")), "an open gate is still open after loading a save")
