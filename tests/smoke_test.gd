extends Node
## Headless smoke test for the prototype room. Drives the hero with scripted
## input and checks that movement, attacks, hit reactions and hero switching
## work. Run:  godot --headless --path . res://tests/smoke_test.tscn

var failures: Array[String] = []
var room: Node
var hero: HeroController
var input := ScriptedInput.new()
var party


func _ready() -> void:
	StoryScene.openings = false
	Party.join(&"sakura")
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func press_ui(action: StringName) -> void:
	Input.action_press(action)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(action)
	await get_tree().process_frame


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func _run() -> void:
	party = Party
	room = load("res://scenes/rooms/test_room.tscn").instantiate()
	add_child(room)
	hero = room.get_node("Hero")
	hero.input = input
	var dummy: Trooper = room.get_node("Dummy")
	var trooper: Trooper = room.get_node("Trooper")
	await frames(20)

	print("Beacon Heroes prototype smoke test")
	check(hero.hero.id == &"renji", "Renji leads by default")
	check(hero.is_on_floor(), "hero stands on the floor")

	var x0 := hero.global_position.x
	input.axis = 1.0
	await frames(30)
	var step_speed := hero.sprite.speed_scale
	input.axis = 0.5
	await frames(30)
	var half_tilt := hero.sprite.speed_scale
	input.axis = 0.0
	check(is_equal_approx(step_speed, 1.0), "steps at the drawn speed at full run (%.2f)" % step_speed)
	check(absf(half_tilt - 0.5) < 0.05, "steps slower with the stick half tilted (%.2f)" % half_tilt)
	check(hero.global_position.x > x0 + 40.0, "walks right (%.0f px)" % (hero.global_position.x - x0))
	check(hero.sprite.animation == &"run", "plays the run animation while moving")
	await frames(20)
	check(hero.sprite.animation == &"idle", "settles back to idle")
	check(hero.sprite.speed_scale == 1.0, "idle plays at its own speed")
	var ignis := AnimatedSprite2D.new()
	SpriteSheet.load_sheet("res://assets/enemies/ignis_rival/anims.json").apply_to(ignis)
	ignis.animation = &"run"
	SpriteSheet.keep_step(ignis, -180.0)
	check(is_equal_approx(ignis.speed_scale, 1.5), "Ignis steps faster when crossing a scene faster (%.2f)" % ignis.speed_scale)
	ignis.frame = 5
	check(SpriteSheet.pushing_off(ignis), "Ignis's run has a push off the floor")
	ignis.free()
	var walker := AnimatedSprite2D.new()
	for who in ["enemies/trooper", "enemies/relay_captain", "npcs/centre_crowd_04", "npcs/gate_nao", "npcs/centre_guard"]:
		SpriteSheet.load_sheet("res://assets/%s/anims.json" % who).apply_to(walker)
		walker.animation = &"walk"
		walker.speed_scale = 0.0
		SpriteSheet.keep_step(walker, 50.0, 0.0)
		check(walker.speed_scale > 0.0, "%s's steps follow how fast they walk (%.2f)" % [who, walker.speed_scale])
	walker.free()

	var y0 := hero.global_position.y
	input.press(&"jump")
	await frames(18)
	check(hero.global_position.y < y0 - 40.0, "full jump rises (%.0f px)" % (y0 - hero.global_position.y))
	input.release(&"jump")
	await frames(60)
	check(hero.is_on_floor(), "lands again")

	input.press(&"jump")
	await frames(2)
	input.release(&"jump")
	var peak := hero.global_position.y
	for i in 30:
		await get_tree().physics_frame
		peak = minf(peak, hero.global_position.y)
	check(y0 - peak < 40.0, "tapping jump gives a short hop (%.0f px)" % (y0 - peak))
	await frames(40)

	# Light combo on the dummy.
	hero.global_position = dummy.global_position + Vector2(-34, 0)
	hero.facing = 1
	await frames(5)
	var hits := [0]
	hero.hit_landed.connect(func(_t: Node, _h: HitInfo) -> void: hits[0] += 1)
	var seen := {}
	for i in 3:
		input.tap(&"attack_light")
		for f in 14:
			await get_tree().physics_frame
			if hero.current_attack:
				seen[hero.current_attack.id] = true
	await frames(40)
	check(dummy.hp < dummy.max_hp, "light attack damages the dummy (hp %d/%d)" % [dummy.hp, dummy.max_hp])
	check(seen.has(&"light2") and seen.has(&"light3"), "light presses chain into a 3-hit combo %s" % str(seen.keys()))
	check(hits[0] >= 2, "combo lands several hits (%d)" % hits[0])

	# Heavy into the rising launcher.
	await frames(120)
	hero.global_position = dummy.global_position + Vector2(-34, 0)
	hero.facing = 1
	await frames(5)
	var before: int = hits[0]
	input.tap(&"attack_heavy")
	await frames(16)
	input.tap(&"attack_heavy")
	seen.clear()
	for f in 40:
		await get_tree().physics_frame
		if hero.current_attack:
			seen[hero.current_attack.id] = true
	check(hits[0] > before, "heavy attack connects")
	check(seen.has(&"rising"), "heavy chains into the rising launcher")
	await frames(60)

	# Air attack.
	input.press(&"jump")
	await frames(8)
	input.tap(&"attack_light")
	await frames(3)
	check(hero.current_attack != null and hero.current_attack.id == &"air", "light in the air is an air attack")
	input.release(&"jump")
	await frames(70)
	check(hero.state == HeroController.State.MOVE and hero.is_on_floor(), "air attack ends on landing")

	# The trooper fights back.
	var hp0 := hero.hp
	hero.global_position = trooper.global_position + Vector2(-30, 0)
	await frames(150)
	check(hero.hp < hp0, "trooper's baton hits the hero (hp %d -> %d)" % [hp0, hero.hp])
	check(party.get_hp(&"renji") == hero.hp, "party tracks the lead's HP")

	# Beat the trooper.
	await frames(60)
	for i in 30:
		if trooper.state == Trooper.State.DEAD:
			break
		hero.global_position.x = trooper.global_position.x - 30.0
		hero.facing = 1
		input.tap(&"attack_light" if i % 4 != 3 else &"attack_heavy")
		await frames(12)
	check(trooper.state == Trooper.State.DEAD, "trooper can be defeated")
	await frames(5)

	# Equipment: the trooper drops a ring, a katana waits on the high ledge.
	var ring_pickup: ItemPickup = null
	for child in room.get_children():
		if child is ItemPickup and child.item_id == &"kindred_ring":
			ring_pickup = child
	# It can land right on the hero, who then has it already.
	check(ring_pickup != null or party.owned.has(&"kindred_ring"), "trooper drops the Kindred Ring")
	if ring_pickup:
		hero.global_position = ring_pickup.global_position
		await frames(5)
	check(party.owned.has(&"kindred_ring"), "walking over the ring picks it up")
	hero.global_position = room.get_node("Stormfang").global_position
	await frames(5)
	check(party.owned.has(&"stormfang"), "Stormfang can be picked up")
	check(party.equipped(&"renji", &"weapon").id == &"ember_katana", "Renji keeps the Ember Katana until he changes it")

	# The pad's A and B (and Enter / Esc) must drive the menus.
	var pad_a := InputEventJoypadButton.new()
	pad_a.button_index = JOY_BUTTON_A
	var pad_b := InputEventJoypadButton.new()
	pad_b.button_index = JOY_BUTTON_B
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	check(InputMap.event_is_action(pad_a, &"ui_accept") and InputMap.event_is_action(enter, &"ui_accept"), "gamepad A and Enter are the menu accept button")
	check(InputMap.event_is_action(pad_b, &"ui_cancel"), "gamepad B is the menu back button")

	# Equip through the pause menu, as a player would.
	var menu = room.get_node("UI/EquipMenu")
	await press_ui(&"pause")
	check(menu.is_open and get_tree().paused, "Start / Esc opens the equip menu and pauses")
	check(menu.gear.choosing and menu.gear.options[menu.gear.option_index].id == &"stormfang", "it opens on the newest gear, Stormfang")
	await press_ui(&"ui_accept")
	check(party.equipped(&"renji", &"weapon").id == &"stormfang", "menu equips Stormfang")
	await press_ui(&"ui_down")        # Body
	await press_ui(&"ui_down")        # Head
	await press_ui(&"ui_down")        # Accessory 1
	await press_ui(&"ui_accept")
	await press_ui(&"ui_accept")      # first owned ring
	check(party.equipped(&"renji", &"acc1") != null and party.equipped(&"renji", &"acc1").id == &"kindred_ring", "menu equips the ring")
	await press_ui(&"pause")
	await frames(3)  # it stays paused until the closing press has passed
	check(not menu.is_open and not get_tree().paused, "menu closes and unpauses")
	check(hero.stats.attack == 4 and is_equal_approx(hero.stats.lifesteal, 0.02), "equipment changes the hero's stats (lifesteal %.2f)" % hero.stats.lifesteal)
	var mat := hero.sprite.material as ShaderMaterial
	check(mat.get_shader_parameter(&"blade_tint").a > 0.0, "Stormfang recolours the blade")

	# Stronger hits, and the ring drains life proportionally without a 1 HP floor.
	HeroController.crits = false  # a lucky critical would change the numbers
	hero.global_position = dummy.global_position + Vector2(-34, 0)
	hero.facing = 1
	await frames(90)
	# Only now: a swing left over from the trooper can still land here and heal.
	party.set_hp(&"renji", 50)
	hero.hp = 50
	var dealt := [0]
	var count_dealt := func(_t: Node, h: HitInfo) -> void: dealt[0] += h.damage
	hero.hit_landed.connect(count_dealt)
	# A half-healed dummy would heal between the two looks at its health.
	for i in 600:
		if dummy.hp >= dummy.max_hp:
			break
		await frames(1)
	var dummy_hp := dummy.hp
	input.tap(&"attack_light")
	await frames(16)
	check(dummy_hp - dummy.hp == 10, "Stormfang light hit deals 6 + 4 (%d)" % (dummy_hp - dummy.hp))
	check(hero.hp == 50, "a single 10-damage hit at 2%% drain does not heal 1 HP (hp %d)" % hero.hp)
	for i in 12:
		if dealt[0] >= 50:
			break
		hero.global_position = dummy.global_position + Vector2(-34, 0)
		hero.facing = 1
		input.tap(&"attack_light")
		await frames(16)
	hero.hit_landed.disconnect(count_dealt)
	var expected_hp := 50 + int(floorf(dealt[0] * 0.02))
	check(dealt[0] >= 50 and hero.hp == expected_hp and hero.hp >= 51, "Kindred Ring heals proportionally across hits (%d dmg -> hp %d, expected %d)" % [dealt[0], hero.hp, expected_hp])
	await frames(60)

	# Levelling: the trooper's XP went to the lead in full, 75% to the bench.
	check(party.get_xp(&"renji") == 25 and party.get_xp(&"sakura") == 18, "trooper XP: lead 25, bench 18 (%d, %d)" % [party.get_xp(&"renji"), party.get_xp(&"sakura")])
	var atk_before: int = party.stats_for(&"renji").attack
	var max_before: int = party.max_hp_of(&"renji")
	var hp_before: int = party.get_hp(&"renji")
	party.gain_xp(1200)
	await frames(2)
	var lvl: int = party.get_level(&"renji")
	check(lvl == 4, "XP levels Renji up (Lv %d)" % lvl)
	check(party.get_level(&"sakura") >= 3 and party.get_level(&"sakura") <= lvl, "Sakura levels from the bench share (Lv %d)" % party.get_level(&"sakura"))
	check(party.stats_for(&"renji").attack > atk_before and party.max_hp_of(&"renji") > max_before, "levels raise attack and max HP")
	check(party.get_hp(&"renji") - hp_before == party.max_hp_of(&"renji") - max_before, "levelling adds the new max HP")
	check(hero.stats.attack == party.stats_for(&"renji").attack, "hero picks up the new stats")
	party.gain_xp(10000000)
	check(party.get_level(&"renji") == party.LEVEL_CAP, "Season 1 caps at level %d" % party.LEVEL_CAP)

	# Hero switching.
	input.tap(&"switch_hero")
	await frames(5)
	check(party.lead.id == &"sakura" and hero.hero.id == &"sakura", "switch puts Sakura in the lead")
	check(hero.sprite.sprite_frames == SpriteSheet.load_sheet("res://assets/heroes/sakura/anims.json").frames, "switch swaps the sprite sheet")
	await frames(30)
	input.tap(&"switch_hero")
	await frames(5)
	check(hero.hero.id == &"renji" and hero.hp == party.get_hp(&"renji"), "switching back keeps Renji's HP")

	print("%d failure(s)" % failures.size())
	Engine.time_scale = 1.0
	get_tree().quit(1 if failures.size() > 0 else 0)
