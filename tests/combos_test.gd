extends Node
## Headless test of character-specific branching combos, pause/delay combos,
## heavy-into-light routes and air cancels for all four heroes. Run:
##   godot --headless --path . --fixed-fps 60 res://tests/combos_test.tscn

const HEROES: Array[StringName] = [&"renji", &"sakura", &"kuro", &"volt"]

var failures: Array[String] = []
var room: Node
var hero: HeroController
var input := ScriptedInput.new()
var start := Vector2.ZERO


func _ready() -> void:
	StoryScene.openings = false
	for id in HEROES:
		Party.join(id)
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
	for i in 60:
		await get_tree().physics_frame
		if hero.state == HeroController.State.MOVE and hero.is_on_floor() and hero._chain_time <= 0.0:
			break
	hero.global_position = start
	hero.velocity = Vector2.ZERO
	hero.facing = 1
	await frames(4)


## Runs a sequence of rapid button taps, recording every AttackData id entered.
func run_chain(buttons: Array[StringName]) -> Array[StringName]:
	var seen: Array[StringName] = []
	for i in buttons.size():
		input.tap(buttons[i])
		var prev := hero.current_attack.id if hero.current_attack else &""
		for f in 45:
			await get_tree().physics_frame
			var cur := hero.current_attack.id if hero.current_attack else &""
			if cur != &"" and (seen.is_empty() or seen[-1] != cur):
				seen.append(cur)
			if cur != &"" and cur != prev and hero.sprite.frame >= hero.current_attack.cancel_frame:
				break
			if hero.state == HeroController.State.MOVE and f > 2:
				break
	return seen


## Taps two lights rapidly, lets light2 finish into the pause window, then taps light.
func run_pause_combo() -> Array[StringName]:
	var seen := await run_chain([&"attack_light", &"attack_light"])
	for f in 40:
		await get_tree().physics_frame
		if hero.state == HeroController.State.MOVE:
			break
	await frames(5)
	input.tap(&"attack_light")
	for f in 20:
		await get_tree().physics_frame
		if hero.current_attack:
			var cur := hero.current_attack.id
			if seen.is_empty() or seen[-1] != cur:
				seen.append(cur)
			break
	return seen


## Jumps, taps air light, then immediately cancels into air heavy without dropping back to MOVE.
func run_air_cancel() -> Array[StringName]:
	var seen: Array[StringName] = []
	input.press(&"jump")
	await frames(10)
	input.release(&"jump")
	input.tap(&"attack_light")
	for f in 20:
		await get_tree().physics_frame
		if hero.current_attack:
			var cur := hero.current_attack.id
			if seen.is_empty() or seen[-1] != cur:
				seen.append(cur)
			if hero.sprite.frame >= hero.current_attack.cancel_frame - 1:
				break
	input.tap(&"attack_heavy")
	for f in 25:
		await get_tree().physics_frame
		if hero.state == HeroController.State.MOVE:
			break
		if hero.current_attack and (seen.is_empty() or seen[-1] != hero.current_attack.id):
			seen.append(hero.current_attack.id)
			break
	return seen


func _run() -> void:
	_test_move_sheets()
	room = load("res://scenes/rooms/test_room.tscn").instantiate()
	add_child(room)
	hero = room.get_node("Hero")
	hero.input = input
	hero.follow_party = false
	for t in get_tree().get_nodes_in_group(&"enemy"):
		t.queue_free()
	await frames(20)
	start = Vector2(850.0, hero.global_position.y)
	await _test_renji()
	await _test_sakura()
	await _test_kuro()
	await _test_volt()
	await _test_combo_fx()
	Sfx.stop_all()
	await frames(5)
	print("COMBOS TEST %s" % ("PASSED" if failures.is_empty() else "FAILED: %d" % failures.size()))
	get_tree().quit(0 if failures.is_empty() else 1)


func _test_move_sheets() -> void:
	print("Combo move animations")
	for id in HEROES:
		var data := Party.get_hero(id)
		var sheet := SpriteSheet.load_sheet(data.sprite_sheet)
		var bad: Array[StringName] = []
		for move in data.moves:
			if not sheet.frames.has_animation(move.animation) or move.active_end >= sheet.frames.get_frame_count(move.animation):
				bad.append(move.id)
		check(bad.is_empty(), "%s: every combo move fits its painted animation %s" % [data.display_name, bad])


func _test_renji() -> void:
	print("Renji combos")
	hero.apply_hero(Party.get_hero(&"renji"))
	await settle()
	var lll := await run_chain([&"attack_light", &"attack_light", &"attack_light"])
	check(lll == [&"light", &"light2", &"light3"], "Renji L-L-L stays standard %s" % str(lll))
	await settle()
	var llh := await run_chain([&"attack_light", &"attack_light", &"attack_heavy"])
	check(llh.has(&"flare_launch"), "Renji L-L-H branches into Flare Launch %s" % str(llh))
	await settle()
	var hll := await run_chain([&"attack_heavy", &"attack_light", &"attack_light"])
	check(hll.size() >= 3 and hll[0] == &"heavy" and hll[1] == &"cinder_cross" and hll[2] == &"ember_sweep", "Renji H-L-L branches into Cinder Cross -> Ember Sweep %s" % str(hll))
	await settle()
	var pause := await run_pause_combo()
	check(pause.has(&"forge_breaker"), "Renji L-L-(pause)-L branches into Forge Breaker %s" % str(pause))
	await settle()
	var air := await run_air_cancel()
	check(air == [&"air", &"falling_ember"], "Renji Air L-H cancels into Falling Ember %s" % str(air))
	await settle()


func _test_sakura() -> void:
	print("Sakura combos")
	hero.apply_hero(Party.get_hero(&"sakura"))
	await settle()
	var llh := await run_chain([&"attack_light", &"attack_light", &"attack_heavy"])
	check(llh.has(&"blossom_lift"), "Sakura L-L-H branches into Blossom Lift %s" % str(llh))
	await settle()
	var lllh := await run_chain([&"attack_light", &"attack_light", &"attack_light", &"attack_heavy"])
	check(lllh.has(&"crescent_finisher"), "Sakura L-L-L-H branches into Crescent Finisher %s" % str(lllh))
	await settle()
	var hll := await run_chain([&"attack_heavy", &"attack_light", &"attack_light"])
	check(hll.size() >= 3 and hll[0] == &"heavy" and hll[1] == &"steel_draw" and hll[2] == &"twin_petals", "Sakura H-L-L branches into Steel Draw -> Twin Petals %s" % str(hll))
	await settle()
	var pause := await run_pause_combo()
	check(pause.has(&"petal_cross"), "Sakura L-L-(pause)-L branches into Petal Cross %s" % str(pause))
	await settle()
	var air := await run_air_cancel()
	check(air == [&"air", &"petal_dive"], "Sakura Air L-H cancels into Petal Dive %s" % str(air))
	await settle()


func _test_kuro() -> void:
	print("Kuro combos")
	hero.apply_hero(Party.get_hero(&"kuro"))
	await settle()
	var lh := await run_chain([&"attack_light", &"attack_heavy"])
	check(lh.has(&"backstep_fan"), "Kuro L-H branches into Backstep Fan %s" % str(lh))
	await settle()
	var llh := await run_chain([&"attack_light", &"attack_light", &"attack_heavy"])
	check(llh.has(&"shadow_reap"), "Kuro L-L-H branches into Shadow Reap %s" % str(llh))
	await settle()
	var hlh := await run_chain([&"attack_heavy", &"attack_light", &"attack_heavy"])
	check(hlh.size() >= 3 and hlh[0] == &"heavy" and hlh[1] == &"swift_cut" and hlh[2] == &"rising_fang", "Kuro H-L-H branches into Swift Cut -> Rising Fang %s" % str(hlh))
	await settle()
	var pause := await run_pause_combo()
	check(pause.has(&"ash_rend"), "Kuro L-L-(pause)-L branches into Ash Rend %s" % str(pause))
	await settle()
	var air := await run_air_cancel()
	check(air == [&"air", &"shadow_drop"], "Kuro Air L-H cancels into Shadow Drop %s" % str(air))
	await settle()


func _test_volt() -> void:
	print("Volt combos")
	hero.apply_hero(Party.get_hero(&"volt"))
	await settle()
	var lh := await run_chain([&"attack_light", &"attack_heavy"])
	check(lh.has(&"static_shock"), "Volt L-H branches into Static Shock %s" % str(lh))
	await settle()
	var llh := await run_chain([&"attack_light", &"attack_light", &"attack_heavy"])
	check(llh.has(&"rail_finisher"), "Volt L-L-H branches into Rail Finisher %s" % str(llh))
	await settle()
	var hlh := await run_chain([&"attack_heavy", &"attack_light", &"attack_heavy"])
	check(hlh.size() >= 3 and hlh[0] == &"heavy" and hlh[1] == &"arc_jab" and hlh[2] == &"arc_upper", "Volt H-L-H branches into Arc Jab -> Arc Upper %s" % str(hlh))
	await settle()
	var pause := await run_pause_combo()
	check(pause.has(&"surge_strike"), "Volt L-L-(pause)-L branches into Surge Strike %s" % str(pause))
	await settle()
	var air := await run_air_cancel()
	check(air == [&"air", &"arc_slam"], "Volt Air L-H cancels into Arc Slam %s" % str(air))
	await settle()


func _test_combo_fx() -> void:
	print("Signature combo FX and afterimages")
	var cases := [
		[&"renji", &"forge_breaker", "Renji Forge Breaker"],
		[&"renji", &"flare_launch", "Renji Flare Launch"],
		[&"sakura", &"petal_cross", "Sakura Petal Cross"],
		[&"kuro", &"shadow_reap", "Kuro Shadow Reap"],
		[&"volt", &"arc_upper", "Volt Arc Upper"],
	]
	for entry in cases:
		var hero_id: StringName = entry[0]
		var move_id: StringName = entry[1]
		var label: String = entry[2]
		hero.apply_hero(Party.get_hero(hero_id))
		await settle()
		var move := hero.hero.get_move(move_id)
		var saw_fx := false
		var saw_ghost := false
		hero._start_attack(move)
		for f in 24:
			await get_tree().physics_frame
			if not get_tree().get_nodes_in_group(&"combo_fx").is_empty():
				saw_fx = true
			if not get_tree().get_nodes_in_group(&"afterimage").is_empty():
				saw_ghost = true
			if saw_fx and saw_ghost:
				break
		check(saw_fx, "%s spawns signature combo FX" % label)
		check(saw_ghost, "%s leaves afterimage ghosts" % label)
		await settle()
