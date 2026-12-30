extends Node
## Headless test for character quest wayfinding and directional guidance:
##   1. WardAtlas.hero_quest_target() resolves waiting & active steps across
##      all three character quests (The Lamp at the Gate, Thirty-Two,
##      Good Morning, Nine), including multi-hop door routing between areas.
##   2. WardAtlas.marks() emits Mark.HERO_QUEST for the current target/doorway
##      and clears it once the quest is finished.
##   3. HeroQuestTracker.direction_for() computes arrows, distances, doorway
##      prompts and HERE states cleanly, including edge cases.
## Run:  godot --headless --path . --fixed-fps 60 res://tests/hero_quest_direction_test.tscn

var failures: Array[String] = []


func _ready() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func open_stage(scene: String) -> CinderWardLevel:
	var level: CinderWardLevel = load(scene).instantiate()
	add_child(level)
	await frames(4)
	return level


func close_stage(level: CinderWardLevel) -> void:
	level.free()
	await frames(2)


func _check_direction_math() -> void:
	print("Direction badge formatting")
	check(HeroQuestTracker.direction_for(Vector2.ZERO, {}).is_empty(),
		"empty target returns empty direction")

	var right_same := HeroQuestTracker.direction_for(Vector2(100, 0), {"next_pos": Vector2(500, 0), "via_door": null, "door_label": ""})
	check(right_same.get("arrow") == "→" and right_same.get("label") == "→ 10m" and not right_same.get("here", true),
		"same-area target to the right shows right arrow and metres (%s)" % str(right_same.get("label", "")))

	var left_same := HeroQuestTracker.direction_for(Vector2(500, 0), {"next_pos": Vector2(100, 0), "via_door": null, "door_label": ""})
	check(left_same.get("arrow") == "←" and left_same.get("label") == "← 10m",
		"same-area target to the left shows left arrow and metres (%s)" % str(left_same.get("label", "")))

	var up_same := HeroQuestTracker.direction_for(Vector2(100, 0), {"next_pos": Vector2(120, -400), "via_door": null, "door_label": ""})
	check(up_same.get("arrow") == "↑" and up_same.get("label") == "↑ 10m",
		"mostly vertical target above shows up arrow (%s)" % str(up_same.get("label", "")))

	var close_same := HeroQuestTracker.direction_for(Vector2(100, 0), {"next_pos": Vector2(140, 0), "via_door": null, "door_label": ""})
	check(close_same.get("here") == true and close_same.get("label") == "HERE",
		"close same-area target shows HERE (%s)" % str(close_same.get("label", "")))

	var dummy_door := BuildingDoor.new()
	var far_door := HeroQuestTracker.direction_for(Vector2(100, 0), {"next_pos": Vector2(900, 0), "via_door": dummy_door, "door_label": "THE GATE STEPS"})
	check(far_door.get("arrow") == "→" and far_door.get("label") == "→ THE GATE STEPS",
		"distant doorway target shows arrow and door label (%s)" % str(far_door.get("label", "")))

	var at_door := HeroQuestTracker.direction_for(Vector2(880, 0), {"next_pos": Vector2(900, 0), "via_door": dummy_door, "door_label": "THE GATE STEPS"})
	check(at_door.get("label") == "ENTER THE GATE STEPS",
		"standing right at the doorway prompts to enter (%s)" % str(at_door.get("label", "")))
	dummy_door.free()


func _check_lamp_at_gate() -> void:
	print("Sakura — The Lamp at the Gate")
	Party.start_over()
	Party.join(&"sakura")
	Party.set_pair([&"renji", &"sakura"])
	var level := await open_stage("res://scenes/levels/cinder_ward.tscn")
	var atlas := level.atlas

	# Before Cinder Ward is cleared: no character quest target.
	check(atlas.hero_quest_target().is_empty(), "no target before ward is cleared")

	# Cleared ward, quest waiting: points to GateStairSakura on main route.
	Party.cleared_missions.append(&"cinder_ward")
	var wait_t := atlas.hero_quest_target()
	check(not wait_t.is_empty() and not wait_t.started and wait_t.via_door == null and absf(wait_t.next_pos.x - 16296.0) < 40.0,
		"waiting quest points to GateStairSakura (x=%.0f)" % wait_t.get("next_pos", Vector2.ZERO).x)
	check(atlas.marks().any(func(m: Dictionary) -> bool: return m.kind == WardAtlas.Mark.HERO_QUEST),
		"WardAtlas.marks() emits Mark.HERO_QUEST for waiting quest")

	# Step 1 (gate_foot): while still on main route, routes through GateStair door.
	Party.start_quest(&"lamp_at_gate")
	var s1_main := atlas.hero_quest_target()
	check(not s1_main.is_empty() and s1_main.via_door != null and "GATE STEPS" in s1_main.door_label.to_upper(),
		"step 1 from main street routes via GateStair door (%s)" % s1_main.get("door_label", ""))

	# Enter GateSteps: step 1 now points directly inside GateSteps, then advances through all steps.
	Party.mark(&"gate_asked")
	var gate_door := level.get_node(^"Stage/Doors/GateStair") as BuildingDoor
	gate_door.travel(level.hero)
	await frames(3)
	var s1_in := atlas.hero_quest_target()
	check(not s1_in.is_empty() and s1_in.via_door == null and s1_in.target_place == atlas.here,
		"inside GateSteps, step 1 points directly to AtTheFoot")

	Party.mark(&"gate_foot")
	var s2 := atlas.hero_quest_target()
	check(not s2.is_empty() and s2.via_door == null and s2.target_pos.x > s1_in.target_pos.x,
		"step 2 advances up the stair to TheNotice")

	Party.mark(&"gate_order")
	var s3 := atlas.hero_quest_target()
	check(not s3.is_empty() and s3.via_door == null and s3.target_place == atlas.here and s3.target_pos.x > 1000.0,
		"step 3 resolves Shepherd boss trigger position inside GateSteps (x=%.0f)" % s3.get("target_pos", Vector2.ZERO).x)

	Party.mark(&"gate_shepherd")
	var s4 := atlas.hero_quest_target()
	check(not s4.is_empty() and s4.via_door == null and s4.target_place == atlas.here,
		"step 4 resolves NaoWakes inside GateSteps")

	Party.mark(&"gate_nao_awake")
	Party.finish_quest(&"lamp_at_gate")
	check(atlas.hero_quest_target().is_empty(), "finishing Lamp at the Gate clears target")
	check(not atlas.marks().any(func(m: Dictionary) -> bool: return m.kind == WardAtlas.Mark.HERO_QUEST),
		"finishing Lamp at the Gate clears Mark.HERO_QUEST")
	await close_stage(level)


func _check_thirty_two() -> void:
	print("Kuro — Thirty-Two")
	Party.start_over()
	Party.join(&"kuro")
	Party.cleared_missions.append(&"ward7")
	Party.set_pair([&"renji", &"kuro"])
	var level := await open_stage("res://scenes/levels/ward7.tscn")
	var atlas := level.atlas

	var wait_t := atlas.hero_quest_target()
	check(not wait_t.is_empty() and wait_t.via_door == null and absf(wait_t.next_pos.x - 270.0) < 40.0,
		"waiting quest points to KuroListens (x=%.0f)" % wait_t.get("next_pos", Vector2.ZERO).x)

	Party.start_quest(&"thirty_two")
	var s1 := atlas.hero_quest_target()
	check(not s1.is_empty() and s1.via_door == null and absf(s1.next_pos.x - 770.0) < 40.0,
		"step 1 points to Lio at the water tank (x=%.0f)" % s1.get("next_pos", Vector2.ZERO).x)

	Party.mark(&"tw_lio")
	var s2_main := atlas.hero_quest_target()
	check(not s2_main.is_empty() and s2_main.via_door != null and "TAILOR" in s2_main.door_label.to_upper(),
		"step 2 from main roofs routes via TailorHatch (%s)" % s2_main.get("door_label", ""))

	# Go down into the Tailor's workshop.
	var hatch := level.get_node(^"Stage/Doors/TailorHatch") as BuildingDoor
	hatch.travel(level.hero)
	await frames(3)
	var s2_in := atlas.hero_quest_target()
	check(not s2_in.is_empty() and s2_in.via_door == null and s2_in.target_place == atlas.here,
		"inside Tailor's, step 2 points directly to TailorFight")

	Party.mark(&"tw_tailor")
	var s3 := atlas.hero_quest_target()
	check(not s3.is_empty() and s3.via_door == null and s3.target_place == atlas.here,
		"step 3 points to TheBox inside Tailor's")

	Party.mark(&"tw_bell")
	var s4_tailor := atlas.hero_quest_target()
	check(not s4_tailor.is_empty() and s4_tailor.via_door != null and "LIFT" in s4_tailor.door_label.to_upper(),
		"step 4 from Tailor's routes via the Lift to HighRoof (%s)" % s4_tailor.get("door_label", ""))

	await close_stage(level)


func _check_good_morning_nine() -> void:
	print("Volt — Good Morning, Nine")
	Party.start_over()
	Party.join(&"volt")
	Party.cleared_missions.append(&"city_centre")
	Party.set_pair([&"renji", &"volt"])
	var level := await open_stage("res://scenes/levels/city_centre.tscn")
	var atlas := level.atlas

	var wait_t := atlas.hero_quest_target()
	check(not wait_t.is_empty() and wait_t.via_door == null and absf(wait_t.next_pos.x - 1580.0) < 40.0,
		"waiting quest points to VoltAtTheScreens (x=%.0f)" % wait_t.get("next_pos", Vector2.ZERO).x)

	# Step 1 (gn_shop) is 2 doors deep from main: main -> SilverArcade -> Polite Company (Works).
	Party.start_quest(&"good_morning_nine")
	var s1_main := atlas.hero_quest_target()
	check(not s1_main.is_empty() and s1_main.via_door != null and "ARCADE" in s1_main.door_label.to_upper(),
		"step 1 from main street routes via Silver Arcade door (%s)" % s1_main.get("door_label", ""))

	# Hop through Silver Arcade door -> should now route via Polite Company (ShopDoor).
	s1_main.via_door.travel(level.hero)
	await frames(3)
	var s1_arcade := atlas.hero_quest_target()
	check(not s1_arcade.is_empty() and s1_arcade.via_door != null and "POLITE COMPANY" in s1_arcade.door_label.to_upper(),
		"inside Silver Arcade, step 1 routes via Polite Company (%s)" % s1_arcade.get("door_label", ""))

	# Hop into Polite Company -> step 1 is right here, then step 2 routes via Goods Lift.
	Party.mark(&"gn_asked")
	s1_arcade.via_door.travel(level.hero)
	await frames(3)
	var s1_shop := atlas.hero_quest_target()
	check(not s1_shop.is_empty() and s1_shop.via_door == null and s1_shop.target_place == atlas.here,
		"inside Polite Company, step 1 points directly to TheShop")

	Party.mark(&"gn_shop")
	var s2_shop := atlas.hero_quest_target()
	check(not s2_shop.is_empty() and s2_shop.via_door != null and "LIFT" in s2_shop.door_label.to_upper(),
		"step 2 from Polite Company routes via Goods Lift (%s)" % s2_shop.get("door_label", ""))

	# Take the Goods Lift down -> steps 2..6 all resolve inside The Works.
	s2_shop.via_door.travel(level.hero)
	await frames(3)
	for pair: Array in [[&"gn_mould", "step 3 (TheList)"], [&"gn_list", "step 4 (TenFight)"], [&"gn_ten", "step 5 (DrawerNine)"], [&"gn_morning", "step 6 (GoodMorning)"]]:
		Party.mark(pair[0])
		var st := atlas.hero_quest_target()
		check(not st.is_empty() and st.via_door == null and st.target_place == atlas.here,
			"inside The Works, %s resolves directly" % pair[1])

	await close_stage(level)


func _run() -> void:
	StoryScene.openings = false
	_check_direction_math()
	await _check_lamp_at_gate()
	await _check_thirty_two()
	await _check_good_morning_nine()
	Sfx.stop_all()
	await frames(5)
	print("%d failure(s)" % failures.size())
	get_tree().quit(1 if failures.size() > 0 else 0)
