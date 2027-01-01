extends Node
## Headless test for returning visits to cleared wards:
##   1. City map lets the player choose "At the start" or "Halfway in" on a
##      cleared ward, skips the prompt on a first-time ward, and steps back
##      cleanly with B / Esc.
##   2. Starting at the start vs halfway in places the hero at the right spot
##      with matching zone progress and skipped earlier story beats.
##   3. Enemy positions are randomised on returning visits (deterministically
##      with a fixed seed, varying across seeds), unchanged on first visits,
##      and always stay on their platform / within ambush arenas / clear of
##      walls and the hero's spawn.
## Run:  godot --headless --path . --fixed-fps 60 res://tests/return_visit_test.tscn

var failures: Array[String] = []
var missions: Array[MissionData] = []


func _ready() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func tap(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame
	await get_tree().process_frame
	ev = InputEventAction.new()
	ev.action = action
	ev.pressed = false
	Input.parse_input_event(ev)
	await get_tree().process_frame


func wait_for_scene(path: String) -> Node:
	for i in 300:
		await get_tree().process_frame
		var now := get_tree().current_scene
		if now and now.scene_file_path == path and now.is_node_ready():
			await frames(8)
			return now
	return null


func _snapshot_enemies(level: CinderWardLevel) -> Dictionary:
	var out := {}
	for node in get_tree().get_nodes_in_group(&"cinder_enemy"):
		if node is Enemy:
			out[str(level.get_path_to(node))] = (node as Enemy)._spawn
	return out


func _check_map_entry_picker() -> void:
	print("City map start / halfway picker")
	Party.start_over()
	Party.join(&"sakura")
	Party.join(&"kuro")
	Party.join(&"volt")
	Party.clear_mission(missions[0].scene)
	get_tree().change_scene_to_file(Saves.HUB_SCENE)
	var hub := await wait_for_scene(Saves.HUB_SCENE) as SafehouseHub
	var map := hub.world_map
	var chosen: Array = []
	map.ward_chosen.disconnect(hub._on_ward_chosen)
	map.ward_chosen.connect(func(w: WardData, heroes: Array[StringName]) -> void:
		chosen.assign([w.id, heroes, map.start_halfway]))

	hub.open_map()
	await frames(12)

	# First-time ward (Ward-7): no entry-point prompt.
	map.selected = map.ward(&"ward7")
	await tap(&"ui_accept")
	await frames(8)
	check(not map.entry_open and chosen.size() == 3 and chosen[0] == &"ward7" and chosen[2] == false,
		"first-time ward skips entry picker and starts at the beginning")

	# Returning ward (Cinder-Ward, cleared) with crew picker: CrewPicker -> entry picker -> back -> confirm halfway.
	chosen.clear()
	map.selected = map.ward(&"cinder_ward")
	await tap(&"ui_accept")
	await frames(8)
	check(map.picker.is_open and not map.entry_open, "returning ward opens crew picker first when crew can be chosen")
	await tap(&"ui_accept")
	await frames(8)
	check(not map.picker.is_open and map.entry_open and not map.start_halfway,
		"confirming crew opens entry picker defaulting to the start")
	await tap(&"ui_cancel")
	await frames(8)
	check(map.picker.is_open and not map.entry_open, "B / Esc from entry picker returns to crew picker")
	await tap(&"ui_accept")
	await frames(8)
	await tap(&"ui_down")
	await frames(4)
	check(map.start_halfway, "down selects halfway in")
	await tap(&"ui_accept")
	await frames(4)
	check(chosen.size() == 3 and chosen[0] == &"cinder_ward" and chosen[2] == true,
		"confirming halfway emits ward_chosen with start_halfway = true")

	# Returning ward when CrewPicker is not needed (solo hero): map -> entry picker -> B returns to map.
	chosen.clear()
	Party.start_over()
	Party.clear_mission(missions[0].scene)
	map.selected = map.ward(&"cinder_ward")
	await tap(&"ui_accept")
	await frames(8)
	check(not map.picker.is_open and map.entry_open and not map.start_halfway,
		"without crew choices, cleared ward opens entry picker directly")
	await tap(&"ui_cancel")
	await frames(8)
	check(not map.entry_open and map.is_open, "B / Esc returns to the city map")

	map.hide_now()
	get_tree().paused = false
	map.ward_chosen.connect(hub._on_ward_chosen)


func _check_halfway_spawn() -> void:
	print("Starting at the start vs halfway in")
	Party.start_over()
	Party.join(&"sakura")
	for m in missions:
		Party.clear_mission(m.scene)

	# Cinder-Ward: start vs halfway
	CinderWardLevel.return_enemy_seed = 101
	Saves.visit(missions[0].scene, false)
	get_tree().change_scene_to_file(missions[0].scene)
	var cw_start := await wait_for_scene(missions[0].scene) as CinderWardLevel
	var start_x := cw_start.hero.global_position.x
	var mid_cp := cw_start.midpoint_checkpoint()
	check(mid_cp != null, "Cinder-Ward has a midpoint checkpoint")
	check(absf(start_x - cw_start.spawn.x) < 40.0, "starting at the start places hero at ward start")

	Saves.visit(missions[0].scene, true)
	get_tree().change_scene_to_file(missions[0].scene)
	var cw_mid := await wait_for_scene(missions[0].scene) as CinderWardLevel
	var cw_mid_cp := cw_mid.midpoint_checkpoint()
	check(cw_mid.hero.global_position.distance_to(cw_mid_cp.global_position) < 40.0,
		"starting halfway in places hero at Cinder-Ward's midpoint checkpoint")
	check(cw_mid.hero.is_on_floor(), "hero stands on solid floor at Cinder-Ward midpoint")
	var skipped_ok := true
	for node in cw_mid.find_children("*", "Node2D", true, false):
		if node is StoryBeat and node.reached_from(cw_mid.hero.global_position) and not node.done:
			skipped_ok = false
	check(skipped_ok, "earlier story beats are marked done when starting halfway in")

	# Verify midpoint spawn on another ward too (Ward-7)
	Saves.visit(missions[1].scene, true)
	get_tree().change_scene_to_file(missions[1].scene)
	var w7_mid := await wait_for_scene(missions[1].scene) as CinderWardLevel
	var w7_cp := w7_mid.midpoint_checkpoint()
	check(w7_cp != null and w7_mid.hero.global_position.distance_to(w7_cp.global_position) < 40.0 and w7_mid.hero.is_on_floor(),
		"starting halfway in works on Ward-7 as well")


func _check_enemy_randomisation() -> void:
	print("Enemy position randomisation on returning visits")
	# First-time visit: enemies stay at exact authored positions.
	Party.start_over()
	CinderWardLevel.return_enemy_seed = 42
	Saves.visit(missions[0].scene, false)
	get_tree().change_scene_to_file(missions[0].scene)
	var first_a := await wait_for_scene(missions[0].scene) as CinderWardLevel
	var pos_first_a := _snapshot_enemies(first_a)

	CinderWardLevel.return_enemy_seed = 999
	Saves.visit(missions[0].scene, false)
	get_tree().change_scene_to_file(missions[0].scene)
	var first_b := await wait_for_scene(missions[0].scene) as CinderWardLevel
	var pos_first_b := _snapshot_enemies(first_b)
	check(pos_first_a == pos_first_b, "first-time visit does not randomise enemy positions")

	# Returning visit: seed 42 vs seed 999 move enemies differently; same seed is reproducible.
	Party.clear_mission(missions[0].scene)
	CinderWardLevel.return_enemy_seed = 42
	Saves.visit(missions[0].scene, true)
	get_tree().change_scene_to_file(missions[0].scene)
	var ret_42a := await wait_for_scene(missions[0].scene) as CinderWardLevel
	var pos_42a := _snapshot_enemies(ret_42a)

	var moved_count := 0
	var hero_pos := ret_42a.hero.global_position
	var safe_from_hero := true
	var grounded_on_floor := true
	var arenas_ok := true

	for path: String in pos_42a:
		var orig: Vector2 = pos_first_a.get(path, Vector2.ZERO)
		var now: Vector2 = pos_42a[path]
		if orig.distance_to(now) > 4.0:
			moved_count += 1
		var e := ret_42a.get_node_or_null(path) as Enemy
		if e and not e.passive:
			if absf(e.global_position.y - hero_pos.y) < 120.0 and absf(e.global_position.x - hero_pos.x) < 140.0:
				safe_from_hero = false
			if e.uses_gravity and not e.is_on_floor():
				grounded_on_floor = false

	for node in ret_42a.find_children("*", "AmbushArena", true, false):
		var arena := node as AmbushArena
		for e in arena._enemies:
			if is_instance_valid(e):
				if e.global_position.x < arena.global_position.x or e.global_position.x > arena.global_position.x + arena.width:
					arenas_ok = false

	check(moved_count >= 10, "returning visit moves enemies from their authored spots (%d moved)" % moved_count)
	check(safe_from_hero, "no relocated enemy spawns right on top of the hero")
	check(grounded_on_floor, "all relocated grounded enemies stand on solid floor")
	check(arenas_ok, "all ambush arena enemies stay inside their arena bounds")

	CinderWardLevel.return_enemy_seed = 999
	Saves.visit(missions[0].scene, true)
	get_tree().change_scene_to_file(missions[0].scene)
	var ret_999 := await wait_for_scene(missions[0].scene) as CinderWardLevel
	var pos_999 := _snapshot_enemies(ret_999)
	check(pos_42a != pos_999, "different return visits produce different enemy positions")

	CinderWardLevel.return_enemy_seed = 42
	Saves.visit(missions[0].scene, true)
	get_tree().change_scene_to_file(missions[0].scene)
	var ret_42b := await wait_for_scene(missions[0].scene) as CinderWardLevel
	var pos_42b := _snapshot_enemies(ret_42b)
	check(pos_42a == pos_42b, "same seed reproduces identical enemy positions")

	CinderWardLevel.return_enemy_seed = -1


func _check_hero_quest_hooks() -> void:
	print("Hero quest hub conversations, map cues and arrival direction")
	# 1. Line-length check for all arrival lines across all hero quests.
	var all_fit := true
	for q_id: StringName in [&"lamp_at_gate", &"thirty_two", &"good_morning_nine"]:
		var q := Party.get_quest(q_id)
		for list: PackedStringArray in [q.arrive_start, q.arrive_halfway]:
			for raw: String in list:
				for branch: String in raw.split(" || "):
					if not StoryCaption.fits(branch):
						all_fit = false
						print("    line too long: %s" % branch)
	check(all_fit, "all hero-quest arrival lines fit within two caption lines")

	# 2. Timing & reward-for-chatting in the bunker: Sakura opens up after Ward-7,
	#    Kuro after Dock 19, Volt after City Centre — never swallowed by later news.
	Party.start_over()
	Party.join(&"sakura")
	Party.join(&"kuro")
	Party.join(&"volt")
	Party.clear_mission(missions[0].scene)  # Cinder Ward only

	var sakura_talks := load("res://data/hub/sakura.tres") as HubTalks
	check(sakura_talks.personal_news(&"Sakura") == null, "Sakura does not bring up the gate steps right after Cinder Ward")
	check(Party.ward_hero_quest(&"cinder_ward") == null, "city map stays quiet before Sakura mentions the steps")
	Party.set_pair([&"renji", &"sakura"])
	check(Party.quest_offered(&"lamp_at_gate"), "organic discovery still works when Sakura is on the team")
	Party.set_pair([&"renji", &"kuro"])
	check(not Party.quest_offered(&"lamp_at_gate"), "organic discovery requires Sakura to be on the team")

	# Clear Ward-7 and Flooded Metro before chatting: main news must NOT swallow the personal talk.
	Party.clear_mission(missions[1].scene)  # Ward-7
	Party.clear_mission(missions[2].scene)  # Flooded Metro
	var metro_news := sakura_talks.news(&"Sakura")
	check(metro_news != null and metro_news.after == &"flooded_metro", "main story news plays first")
	sakura_talks.hear(&"Sakura", metro_news)
	check(sakura_talks.news(&"Sakura") == null, "personal talk does not light the amber news diamond")
	var personal := sakura_talks.personal_news(&"Sakura")
	check(personal != null and personal.gives_mark == &"hub_hint_lamp_at_gate",
		"chatting again rewards the player with Sakura's personal conversation")
	sakura_talks.hear(&"Sakura", personal)
	check(Party.has_mark(&"hub_hint_lamp_at_gate"), "hearing the hub conversation sets the quest hint mark")
	check(Party.ward_hero_quest(&"cinder_ward") == Party.get_quest(&"lamp_at_gate"),
		"city map now knows Sakura mentioned Cinder Ward")
	check(Party.known_hero_quest(&"sakura", &"cinder_ward") == Party.get_quest(&"lamp_at_gate"),
		"crew picker now knows Sakura's hint for Cinder Ward")

	# Kuro waits until Dock 19; Volt waits until City Centre.
	var kuro_talks := load("res://data/hub/kuro.tres") as HubTalks
	var volt_talks := load("res://data/hub/volt.tres") as HubTalks
	check(kuro_talks.personal_news(&"Kuro") == null, "Kuro does not bring up Ward-7 before Dock 19")
	Party.clear_mission(missions[3].scene)  # Dock 19
	check(kuro_talks.personal_news(&"Kuro") != null and kuro_talks.personal_news(&"Kuro").gives_mark == &"hub_hint_thirty_two",
		"Kuro's personal talk unlocks after Dock 19")
	check(volt_talks.personal_news(&"Volt") == null, "Volt does not bring up the screens before City Centre")
	Party.clear_mission(missions[4].scene)  # City Centre
	check(volt_talks.personal_news(&"Volt") != null and volt_talks.personal_news(&"Volt").gives_mark == &"hub_hint_good_morning_nine",
		"Volt's personal talk unlocks after City Centre")

	# Starting a quest organically suppresses its bunker hint talk.
	Party.start_quest(&"thirty_two")
	check(kuro_talks.personal_news(&"Kuro") == null, "starting a quest organically suppresses its bunker hint talk")

	# 3. Load-in story direction: fires for start and halfway when heard + hero in pair,
	#    silent when hero isn't in pair or quest is already active.
	Party.set_pair([&"renji", &"sakura"])
	Saves.visit(missions[0].scene, false)
	get_tree().change_scene_to_file(missions[0].scene)
	var cw_start := await wait_for_scene(missions[0].scene) as CinderWardLevel
	await frames(50)
	var box_start := cw_start.get_node_or_null(^"UI/StoryCaption") as StoryCaption
	check(box_start != null and not box_start._text.is_empty() and "Quiet Block" in box_start._text,
		"loading at start with Sakura plays start-of-ward direction (%s)" % (box_start._text if box_start else "none"))

	Saves.visit(missions[0].scene, true)
	get_tree().change_scene_to_file(missions[0].scene)
	var cw_half := await wait_for_scene(missions[0].scene) as CinderWardLevel
	await frames(50)
	var box_half := cw_half.get_node_or_null(^"UI/StoryCaption") as StoryCaption
	var half_said := box_half._text if box_half else ""
	if half_said.is_empty() and box_half and not box_half._queue.is_empty():
		half_said = str(box_half._queue[0].get("line", ""))
	check("platforms" in half_said,
		"loading halfway in with Sakura plays halfway direction (%s)" % half_said)

	Party.set_pair([&"renji", &"kuro"])
	Saves.visit(missions[0].scene, false)
	get_tree().change_scene_to_file(missions[0].scene)
	var cw_other := await wait_for_scene(missions[0].scene) as CinderWardLevel
	await frames(50)
	var box_other := cw_other.get_node_or_null(^"UI/StoryCaption") as StoryCaption
	check(box_other == null or (box_other._text.is_empty() and box_other._queue.is_empty()),
		"loading without Sakura does not play Sakura's arrival direction")


func _run() -> void:
	get_tree().current_scene = null
	missions = MissionData.all()
	Settings.all_wards_open = false
	Saves.slot = 0
	await _check_map_entry_picker()
	await _check_halfway_spawn()
	await _check_enemy_randomisation()
	await _check_hero_quest_hooks()
	print("%d failure(s)" % failures.size())
	Sfx.stop_all()
	Music.stop(0.0)
	await get_tree().create_timer(0.2).timeout
	get_tree().quit(1 if failures else 0)
