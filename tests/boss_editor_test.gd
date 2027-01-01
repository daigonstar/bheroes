extends Node
## Tests the Boss Editor system: BossData & BossMoveData resources, validation,
## .tres round-trips, sprite-sheet anims.json building, CustomBoss runtime
## (including predictability_multiplier, moves, specials and habit counters),
## CustomBossFight lifecycle, and BossCatalogue level placement.

const TMP_DIR := "user://boss_editor_test_tmp"

var failures := 0


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures += 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_prepare_tmp()
	_test_boss_move_data()
	_test_boss_data_roundtrip_and_validation()
	_test_sheet_builder()
	await _test_custom_boss_runtime()
	await _test_custom_boss_fight()
	_test_catalogue_discovery_and_placement()
	_cleanup_tmp()
	print("boss_editor_test: %s" % ("all good" if failures == 0 else "%d failed" % failures))
	get_tree().quit(1 if failures else 0)


func _prepare_tmp() -> void:
	_cleanup_tmp()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TMP_DIR))


func _cleanup_tmp() -> void:
	var abs_dir := ProjectSettings.globalize_path(TMP_DIR)
	if not DirAccess.dir_exists_absolute(abs_dir):
		return
	_remove_dir_recursive(abs_dir)


func _remove_dir_recursive(abs_dir: String) -> void:
	var dir := DirAccess.open(abs_dir)
	if dir == null:
		return
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if name != "." and name != "..":
			var full := abs_dir.path_join(name)
			if dir.current_is_dir():
				_remove_dir_recursive(full)
			else:
				DirAccess.remove_absolute(full)
		name = dir.get_next()
	dir.list_dir_end()
	DirAccess.remove_absolute(abs_dir)


func _make_sample_boss(sheet_path: String = "res://assets/enemies/relay_captain/anims.json") -> BossData:
	var data := BossData.new()
	data.id = &"iron_warden"
	data.display_name = "Iron Warden"
	data.subtitle = "Test Foundry"
	data.sprite_sheet = sheet_path
	data.max_hp = 1200
	data.power = 1.5
	data.bite = 0.55
	data.poise_max = 220.0
	data.pace = 0.9
	data.late_swings = 0.2
	data.patience = 5.0
	data.patience_late = 3.5
	data.predictability_multiplier = 1.0
	data.turns_at = 0.5
	data.last_stand_at = 0.25
	data.weak_words = "OVERHEATED"
	data.answer_mashing = &"slash_1"
	data.answer_guarding = &"breaker"
	data.answer_jumping = &"sky_cut"
	data.punish_heal_move = &"bolt_burst"
	data.phase_two_move = &"roar"
	data.music_track = &"boss_relay_captain"
	data.song_kicks_in = 12.0
	data.choruses = PackedFloat32Array([50.0, 100.0])
	data.meeting = PackedStringArray(["WARDEN: Step back."])
	data.weakness_hint = PackedStringArray(["LANTERN: Wait for the heavy swing to miss."])

	var slash := BossMoveData.new()
	slash.id = &"slash_1"
	slash.anim = &"sweep_1"
	slash.windup = 0.45
	slash.active = 0.16
	slash.recovery = 0.4
	slash.cooldown = 0.6
	slash.damage = 14
	slash.hitbox = Rect2(0, -56, 64, 24)
	slash.min_range = 0.0
	slash.max_range = 90.0
	slash.weight = 1.5
	slash.follow_up_id = &"breaker"

	var breaker := BossMoveData.new()
	breaker.id = &"breaker"
	breaker.anim = &"pommel"
	breaker.windup = 0.55
	breaker.active = 0.2
	breaker.recovery = 0.8
	breaker.cooldown = 1.0
	breaker.damage = 20
	breaker.hitbox = Rect2(0, -54, 48, 42)
	breaker.unblockable = true
	breaker.armour = true
	breaker.stuck = 1.4
	breaker.min_range = 0.0
	breaker.max_range = 100.0
	breaker.weight = 1.0

	var sky_cut := BossMoveData.new()
	sky_cut.id = &"sky_cut"
	sky_cut.anim = &"cleave"
	sky_cut.windup = 0.5
	sky_cut.active = 0.18
	sky_cut.recovery = 0.7
	sky_cut.cooldown = 0.9
	sky_cut.damage = 16
	sky_cut.hitbox = Rect2(4, -84, 58, 74)
	sky_cut.launches = true
	sky_cut.min_range = 0.0
	sky_cut.max_range = 120.0
	sky_cut.weight = 0.8

	var bolt_burst := BossMoveData.new()
	bolt_burst.id = &"bolt_burst"
	bolt_burst.anim = &"draw_cut"
	bolt_burst.is_special = true
	bolt_burst.special_kind = BossMoveData.SpecialKind.PROJECTILE
	bolt_burst.windup = 0.45
	bolt_burst.active = 0.2
	bolt_burst.recovery = 0.6
	bolt_burst.cooldown = 1.2
	bolt_burst.damage = 12
	bolt_burst.special_count = 3
	bolt_burst.special_speed = 280.0
	bolt_burst.special_spread = 18.0
	bolt_burst.min_range = 90.0
	bolt_burst.max_range = 420.0
	bolt_burst.weight = 1.0

	var lines := BossMoveData.new()
	lines.id = &"grid_cut"
	lines.anim = &"sheathed"
	lines.is_special = true
	lines.special_kind = BossMoveData.SpecialKind.STRIKE_LINES
	lines.windup = 0.5
	lines.active = 0.25
	lines.recovery = 0.8
	lines.cooldown = 1.5
	lines.damage = 15
	lines.special_count = 3
	lines.special_wait = 0.7
	lines.special_spread = 90.0
	lines.phase_min = 2
	lines.min_range = 0.0
	lines.max_range = 500.0
	lines.weight = 1.2

	var roar := BossMoveData.new()
	roar.id = &"roar"
	roar.anim = &"overclock"
	roar.is_special = true
	roar.special_kind = BossMoveData.SpecialKind.PHASE_ROAR
	roar.windup = 0.6
	roar.active = 0.2
	roar.recovery = 0.2
	roar.cooldown = 0.3
	roar.armour = true
	roar.damage = 0
	roar.special_power_bonus = 4
	roar.min_range = 0.0
	roar.max_range = 999.0
	roar.weight = 0.0

	data.moves = [slash, breaker, sky_cut, bolt_burst, lines, roar]
	return data


func _test_boss_move_data() -> void:
	var m := BossMoveData.new()
	m.id = &"heavy_swing"
	m.anim = &"cleave"
	m.windup = 0.7
	m.active = 0.2
	m.recovery = 0.8
	m.damage = 22
	m.hitbox = Rect2(4, -60, 56, 48)
	m.unblockable = true
	m.stuck = 1.5

	var em := m.to_enemy_move()
	check(em != null and em.id == &"heavy_swing", "BossMoveData converts to EnemyMove with id")
	check(em.anim == &"cleave" and em.damage == 22, "BossMoveData preserves anim and damage")
	check(em.unblockable and is_equal_approx(em.stuck, 1.5), "BossMoveData preserves unblockable and stuck")
	check(em.hitbox == Rect2(4, -60, 56, 48), "BossMoveData preserves hitbox rect")

	var bad := BossMoveData.new()
	bad.id = &""
	bad.windup = -1.0
	bad.active = 0.0
	bad.damage = -5
	var errs := bad.validate()
	check(errs.size() >= 2, "BossMoveData.validate catches missing id and invalid timings/damage")


func _test_boss_data_roundtrip_and_validation() -> void:
	var data := _make_sample_boss()
	check(data.validate().is_empty(), "valid sample BossData passes validation")

	var path := TMP_DIR.path_join("iron_warden.tres")
	var err := ResourceSaver.save(data, path)
	check(err == OK, "BossData saves to .tres cleanly")

	var loaded := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as BossData
	check(loaded != null, "BossData reloads from .tres")
	check(loaded.id == &"iron_warden" and loaded.display_name == "Iron Warden", "BossData identity round-trips")
	check(loaded.max_hp == 1200 and is_equal_approx(loaded.power, 1.5), "BossData stats round-trip")
	check(is_equal_approx(loaded.predictability_multiplier, 1.0), "BossData predictability_multiplier round-trips")
	check(loaded.moves.size() == 6, "BossData moves array round-trips (%d)" % loaded.moves.size())
	check(loaded.find_move(&"bolt_burst") != null and loaded.find_move(&"bolt_burst").special_kind == BossMoveData.SpecialKind.PROJECTILE,
		"BossData special move properties round-trip")

	var broken := BossData.new()
	broken.id = &""
	broken.display_name = ""
	broken.max_hp = 0
	broken.predictability_multiplier = -0.5
	broken.answer_mashing = &"nonexistent_move"
	var issues := broken.validate()
	check(issues.size() >= 4, "BossData.validate catches empty fields, bad multiplier, missing moves and bad counter ref")


func _test_sheet_builder() -> void:
	var sheet_dir := TMP_DIR.path_join("test_sheet")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(sheet_dir))
	var png_path := sheet_dir.path_join("sheet.png")
	var img := Image.create(192, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.8, 0.2, 0.2, 1.0))
	check(img.save_png(ProjectSettings.globalize_path(png_path)) == OK, "created sample sprite sheet PNG")

	var anim_rows: Array[Dictionary] = [
		{"name": "idle", "row": 0, "frames": 3, "fps": 6.0, "loop": true},
		{"name": "attack", "row": 1, "frames": 2, "fps": 12.0, "loop": false},
	]
	var json_path := sheet_dir.path_join("anims.json")
	var build_res := BossSheetBuilder.write_anims_json(json_path, {
		"id": "test_boss",
		"sheet": "sheet.png",
		"cell_w": 64,
		"cell_h": 64,
		"anchor_x": 32,
		"anchor_y": 60,
		"density": 1,
		"animations": anim_rows,
	})
	check(build_res.get("ok", false) == true, "BossSheetBuilder writes anims.json")

	var parsed := BossSheetBuilder.read_anims_json(json_path)
	check(not parsed.is_empty(), "BossSheetBuilder reads back generated anims.json")
	check(int(parsed.get("cell_w", 0)) == 64 and int(parsed.get("cell_h", 0)) == 64,
		"generated sheet has expected cell_size")
	check(int(parsed.get("anchor_x", 0)) == 32 and int(parsed.get("anchor_y", 0)) == 60,
		"generated sheet has expected anchor")
	var anim_names := BossSheetBuilder.list_animations(json_path)
	check(anim_names.has("idle") and anim_names.has("attack"),
		"generated sheet lists idle and attack animations")

	var existing_sheet := SpriteSheet.load_sheet("res://assets/enemies/relay_captain/anims.json")
	check(existing_sheet != null and existing_sheet.frames.has_animation(&"idle"),
		"SpriteSheet.load_sheet loads existing project boss sheet")

	var bad_res := BossSheetBuilder.write_anims_json(json_path, {
		"id": "bad",
		"sheet": "missing.png",
		"cell_w": 0,
		"cell_h": 64,
		"animations": [],
	})
	check(bad_res.get("ok", true) == false, "BossSheetBuilder rejects zero cell size and empty animations")


func _test_custom_boss_runtime() -> void:
	var boss_scene := load("res://scenes/enemies/custom_boss.tscn") as PackedScene
	check(boss_scene != null, "custom_boss.tscn loads")
	if boss_scene == null:
		return

	var arena := Node2D.new()
	add_child(arena)

	var boss := boss_scene.instantiate() as CustomBoss
	var data := _make_sample_boss()
	boss.boss_data = data
	boss.arena = Vector2(0.0, 800.0)
	arena.add_child(boss)
	await get_tree().physics_frame

	check(boss.max_hp == 1200 and boss.hp == 1200, "CustomBoss applies max_hp from BossData")
	check(is_equal_approx(boss.power, 1.5) and is_equal_approx(boss.bite, 0.55), "CustomBoss applies power and bite")
	check(boss.display_name == "Iron Warden", "CustomBoss applies display_name")
	check(boss.sprite.sprite_frames != null, "CustomBoss loads sprite sheet from BossData")

	# Predictability multiplier scaling (deterministic vs unpredictable).
	boss.predictability_multiplier = 0.0
	check(is_equal_approx(boss.effective_late_swings(), 0.0), "predictability_multiplier 0.0 disables late swings")
	check(boss.effective_patience() > boss.patience, "predictability_multiplier 0.0 makes boss more patient/predictable")

	boss.predictability_multiplier = 2.0
	check(boss.effective_late_swings() > boss.late_swings, "predictability_multiplier 2.0 raises late swing rate")
	check(boss.effective_patience() < boss.patience, "predictability_multiplier 2.0 tightens anti-mash patience")

	# Deterministic move selection when predictability_multiplier == 0.0.
	boss.predictability_multiplier = 0.0
	boss.set_rng_seed(42)
	var first_pick := boss.pick_move_for_distance(60.0)
	var second_pick := boss.pick_move_for_distance(60.0)
	check(first_pick != null and second_pick != null and first_pick.id != second_pick.id,
		"predictability_multiplier 0.0 cycles through eligible moves deterministically")

	# Habit counter resolution.
	var mash_reply := boss._answer_to(BossRead.MASHING)
	var guard_reply := boss._answer_to(BossRead.GUARDING)
	var jump_reply := boss._answer_to(BossRead.JUMPING)
	var heal_reply := boss._punish_heal()
	check(mash_reply != null and mash_reply.id == &"slash_1", "CustomBoss resolves mashing habit counter")
	check(guard_reply != null and guard_reply.id == &"breaker", "CustomBoss resolves guarding habit counter")
	check(jump_reply != null and jump_reply.id == &"sky_cut", "CustomBoss resolves jumping habit counter")
	check(heal_reply != null and heal_reply.id == &"bolt_burst", "CustomBoss resolves heal punish move")

	# Projectile special spawns Bolts.
	var before_bolts := get_tree().get_nodes_in_group(Bolt.GROUP).size()
	boss.trigger_special(data.find_move(&"bolt_burst"))
	var after_bolts := get_tree().get_nodes_in_group(Bolt.GROUP).size()
	check(after_bolts - before_bolts == 3, "PROJECTILE special spawns configured number of Bolts (%d)" % (after_bolts - before_bolts))

	# Strike-line special spawns StrikeLines.
	var before_lines := get_tree().get_nodes_in_group(&"strike_line").size()
	boss.trigger_special(data.find_move(&"grid_cut"))
	var after_lines := get_tree().get_nodes_in_group(&"strike_line").size()
	check(after_lines - before_lines == 3, "STRIKE_LINES special spawns configured StrikeLines (%d)" % (after_lines - before_lines))

	StrikeLine.clear(get_tree())
	for b in get_tree().get_nodes_in_group(Bolt.GROUP):
		b.queue_free()
	arena.queue_free()
	await get_tree().physics_frame


func _test_custom_boss_fight() -> void:
	var holder := Node2D.new()
	add_child(holder)

	var fight := CustomBossFight.new()
	fight.boss_data = _make_sample_boss()
	fight.arena_left = 100.0
	fight.arena_right = 900.0
	fight.trigger_x = 200.0
	fight.floor_y = 150.0
	fight.introduced = true
	holder.add_child(fight)
	await get_tree().physics_frame

	check(fight.boss_title == "IRON WARDEN", "CustomBossFight syncs boss_title from BossData")
	check(fight.boss_subtitle == "Test Foundry", "CustomBossFight syncs boss_subtitle from BossData")

	var started_count := [0]  # a lambda only changes what it shares, so these are arrays
	var beaten_count := [0]
	fight.started.connect(func() -> void: started_count[0] += 1)
	fight.beaten.connect(func() -> void: beaten_count[0] += 1)

	fight.start_fight()
	await get_tree().physics_frame
	check(started_count[0] == 1 and fight.boss != null, "CustomBossFight spawns CustomBoss on start_fight")
	check(fight.boss.arena == Vector2(100.0, 900.0), "CustomBossFight passes arena bounds to CustomBoss")

	fight.boss.defeated.emit(fight.boss)
	await get_tree().physics_frame
	check(beaten_count[0] == 1 and fight.phase == 3, "CustomBossFight marks fight beaten when CustomBoss is defeated")

	holder.queue_free()
	await get_tree().physics_frame


func _test_catalogue_discovery_and_placement() -> void:
	var levels := BossCatalogue.list_levels()
	check(levels.size() >= 5, "BossCatalogue discovers stage levels (%d)" % levels.size())
	var sheets := BossCatalogue.list_sprite_sheets()
	check(sheets.size() >= 5, "BossCatalogue discovers enemy sprite sheets (%d)" % sheets.size())
	var tracks := BossCatalogue.list_music_tracks()
	check(tracks.size() >= 1, "BossCatalogue discovers music tracks (%d)" % tracks.size())

	# Save a BossData into tmp and place it into a synthetic level scene copy.
	var boss_path := TMP_DIR.path_join("iron_warden.tres")
	var data := _make_sample_boss()
	ResourceSaver.save(data, boss_path)

	var level_path := TMP_DIR.path_join("mock_level.tscn")
	var root := Node2D.new()
	root.name = "MockLevel"
	var stage := Node2D.new()
	stage.name = "Stage"
	root.add_child(stage)
	stage.owner = root
	var packed := PackedScene.new()
	packed.pack(root)
	ResourceSaver.save(packed, level_path)
	root.free()

	var place_res := BossCatalogue.place_boss_in_level(level_path, boss_path, {
		"arena_left": 1200.0,
		"arena_width": 960.0,
		"trigger_offset": 140.0,
		"floor_y": 150.0,
	})
	check(place_res.get("ok", false) == true, "BossCatalogue places CustomBossFight in level scene")

	var placed := BossCatalogue.list_bosses_in_level(level_path)
	check(placed.size() == 1 and placed[0].get("boss_data_path", "") == boss_path,
		"BossCatalogue reads placed CustomBossFight back from saved level")
	check(is_equal_approx(float(placed[0].get("arena_left", 0.0)), 1200.0),
		"BossCatalogue persists arena_left in level scene")

	var remove_res := BossCatalogue.remove_boss_from_level(level_path, String(placed[0].get("node_name", "")))
	check(remove_res.get("ok", false) == true, "BossCatalogue removes placed CustomBossFight cleanly")
	check(BossCatalogue.list_bosses_in_level(level_path).is_empty(),
		"Removed CustomBossFight is no longer present in level scene")
