extends Node
## Headless test of bosses that react to the player: human bosses stand no taller
## than the heroes, high swings pass over a crouch, mashing gets turned aside and
## answered, parrying that answer leaves the boss wide open, and a guard held for
## too long gets a move that goes through it. Run:
##   godot --headless --path . --fixed-fps 60 res://tests/boss_read_test.tscn

const HUMANS := ["relay_captain", "escort_sergeant", "arch_cantor", "clinic_director", "tailor", "ignis_rival", "tam", "chrono"]
const TALLEST := 77.0
## Swings that pass over a crouching hero, and one from the same boss that doesn't.
const HIGH := {
	"relay_captain": [&"_sweep_1", &"_sweep_2"], "escort_sergeant": [&"_baton_1", &"_baton_2"],
	"arch_cantor": [&"_procession", &"_toll_2"], "clinic_director": [&"_round_1", &"_round_2"],
	"ignis_rival": [&"_jab", &"_sweep"], "bruiser": [&"_haymaker", &"_slam"], "chrono": [&"_cut_1", &"_cut_2"],
}

var failures: Array[String] = []
var room: Node
var hero: HeroController
var input := ScriptedInput.new()
var start := Vector2.ZERO


func _ready() -> void:
	StoryScene.openings = false
	HeroController.crits = false
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		_no_pause()


## Hit pauses run on the wall clock, which means nothing at this speed.
func _no_pause() -> void:
	GameFeel._hitstop_until_ms = 0
	Engine.time_scale = 1.0


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func until(cond: Callable, limit: int) -> bool:
	for i in limit:
		await get_tree().physics_frame
		_no_pause()
		if cond.call():
			return true
	return false


func settle() -> void:
	input.axis = 0.0
	input.held.clear()
	await frames(20)
	await until(func() -> bool: return hero.state == HeroController.State.MOVE and hero.is_on_floor(), 400)
	hero.global_position = start
	hero.velocity = Vector2.ZERO
	hero.facing = 1
	hero._invulnerable = 0.0
	hero.edge = 0
	Party.restore_hp()
	hero.hp = Party.max_hp_of(hero.hero.id)
	await frames(3)


## A boss of this kind, standing still in front of the hero.
func bring(id: String, gap := 34.0) -> Enemy:
	var foe: Enemy = load("res://scenes/enemies/%s.tscn" % id).instantiate()
	foe.position = start + Vector2(gap, 0)
	room.add_child(foe)
	foe.facing = -1
	foe._cooldown = 99.0
	if foe is BossBody:
		foe.late_swings = 0.0
	await frames(2)
	return foe


func jab(foe: Enemy) -> int:
	var before := foe.hp
	hero.projectile_hits(hero.hero.get_move(hero.hero.ground_light), Rect2(foe.global_position + Vector2(-20, -60), Vector2(40, 60)), [], hero.facing)
	return before - foe.hp


func _run() -> void:
	print("Boss read test")
	room = load("res://scenes/rooms/test_room.tscn").instantiate()
	add_child(room)
	hero = room.get_node("Hero")
	hero.input = input
	for t in get_tree().get_nodes_in_group(&"enemy"):
		t.process_mode = Node.PROCESS_MODE_DISABLED
		t.position.y += 5000.0
	await frames(120)
	start = hero.global_position
	await _sizes()
	await _over_a_crouch()
	await _mashing()
	await _behind()
	await _guarding()
	print("%d failure(s)" % failures.size())
	Engine.time_scale = 1.0
	Sfx.stop_all()
	await frames(5)
	get_tree().quit(1 if failures.size() > 0 else 0)


func _sizes() -> void:
	for id: String in HUMANS:
		var foe: BossBody = load("res://scenes/enemies/%s.tscn" % id).instantiate()
		var sheet: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(foe.sprite_sheet))
		var idle: Dictionary = sheet.animations.idle
		var top := 0.0
		for box: Array in idle.boxes:
			top = maxf(top, float(sheet.anchor_y) - float(box[5]))
		top *= (foe.get_node(^"Visual/Sprite") as Node2D).scale.y
		check(top <= TALLEST, "%s stands no taller than the heroes (%d px)" % [id, roundi(top)])
		foe.free()


func _over_a_crouch() -> void:
	for id: String in HIGH:
		var got := []
		for low in 2:
			for duck: bool in [false, true]:
				await settle()
				var foe := await bring(id)
				if duck:
					input.held[&"move_down"] = true
				await frames(10)
				var before := hero.hp
				foe.start_move(foe.get(HIGH[id][low]))
				await until(func() -> bool: return foe.state == Enemy.State.RECOVER or hero.hp < before, 200)
				got.append(hero.hp < before)
				foe.queue_free()
		check(got == [true, false, true, true], "%s: the high swing passes over a crouch, the low one doesn't %s" % [id, got])


func _mashing() -> void:
	await settle()
	var foe: RelayCaptain = await bring("relay_captain")
	var hits := 0
	while hits < 12 and foe.current_move == null:
		jab(foe)
		hits += 1
	check(hits == 6 and foe.current_move != null and foe.current_move.id == BossBody.COUNTER, "the hit after %d in a row is turned aside" % (hits - 1))
	check(hero.state == HeroController.State.HURT and hero.hp == Party.max_hp_of(hero.hero.id), "which throws the hero off, unhurt")
	check(jab(foe) == 0, "nothing gets through while the answer comes")
	var first_counter_damage := foe.current_move.damage
	var before := hero.hp
	await until(func() -> bool: return hero.hp < before, 90)
	check(hero.hp < before, "and the answer hits whoever just stands there")
	check(foe.reads.fooled >= 1, "it remembers who fell for it")
	# Even after repeated counters, the floor allows a 3-hit string before turning aside.
	await until(func() -> bool: return foe.state == Enemy.State.IDLE, 120)
	foe.reads.fooled = 6
	var floor_hits := 0
	while floor_hits < 12 and foe.current_move == null:
		jab(foe)
		floor_hits += 1
	check(floor_hits == 4 and foe.current_move != null and foe.current_move.id == BossBody.COUNTER, "even at minimum patience, 3 hits land before the 4th is turned aside")
	check(foe.current_move.damage > first_counter_damage, "repeat counters hit harder than the first")
	foe.queue_free()
	# Again, with a parry.
	await settle()
	foe = await bring("relay_captain")
	for i in 6:
		jab(foe)
	await until(func() -> bool: return foe.state == Enemy.State.WINDUP and foe.current_move.windup - foe._state_time < 0.07, 90)
	hero.facing = 1
	input.press(&"guard")
	check(await until(func() -> bool: return foe.weak_left > 0.0, 30), "parrying the answer leaves it wide open")
	input.release(&"guard")
	check(foe.reads.fooled == 0, "and it has to start again")
	foe.queue_free()
	# With a breath in between.
	await settle()
	foe = await bring("relay_captain")
	for i in 15:
		jab(foe)
		if i % 5 == 4:
			await frames(roundi(BossRead.BREATH * 60.0) + 20)
	check(foe.current_move == null, "five hits at a time are never too many")
	foe.queue_free()


func _behind() -> void:
	await settle()
	var foe: RelayCaptain = await bring("relay_captain")
	foe.facing = 1
	for i in 9:
		foe.facing = 1
		jab(foe)
	check(foe.current_move == null, "hits on its back aren't turned aside")
	foe.queue_free()


func _guarding() -> void:
	await settle()
	var foe: RelayCaptain = await bring("relay_captain")
	input.press(&"guard")
	check(await until(func() -> bool: return foe.current_move != null, 150) and foe.current_move.unblockable, "a guard held up gets a move that goes through it")
	input.release(&"guard")
	foe.queue_free()
	await frames(3)
