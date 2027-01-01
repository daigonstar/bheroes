extends Node
## Tests Creator Studio's core data layer (StudioData) and Party's one-shot
## playtest loader: resource listing/creation/duplication/validation, audio
## discovery, playtest state round-trip, New Area Wizard, and Stage Palette.

const TMP_DIR := "user://creator_studio_test_tmp"

var failures := 0


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures += 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_catalogues()
	_test_quest_validation()
	_test_create_and_duplicate_resources()
	_test_audio_catalogue()
	_test_playtest_roundtrip()
	_test_area_wizard()
	_test_stage_palette()
	_cleanup_tmp()
	print("creator_studio_test: %s" % ("all good" if failures == 0 else "%d failed" % failures))
	get_tree().quit(1 if failures else 0)


func _test_catalogues() -> void:
	check(StudioData.list_quests().size() >= 10, "lists project quests")
	check(StudioData.list_lore().size() >= 20, "lists project lore entries")
	check(StudioData.list_collectables().size() >= 10, "lists project collectables")
	check(StudioData.list_items().size() >= 10, "lists project equipment items")
	check(StudioData.list_consumables().size() >= 3, "lists project consumables")
	check(StudioData.list_heroes().size() == 4, "lists all four heroes")
	check(StudioData.list_ward_ids().has(&"cinder_ward"), "lists ward / mission IDs")
	check(StudioData.list_playable_scenes().has("res://scenes/hub/safehouse.tscn"), "lists playable scenes including bunker")


func _test_quest_validation() -> void:
	var good := QuestData.new()
	good.id = &"test_good"
	good.title = "Test Quest"
	good.ward = &"cinder_ward"
	good.reward_item = &"ember_katana"
	var step := QuestStep.new()
	step.text = "Find the key"
	step.needs = [&"test_key"]
	good.steps = [step]
	check(StudioData.validate_quest(good).is_empty(), "valid quest produces no warnings")

	var bad := QuestData.new()
	bad.id = &""
	bad.title = ""
	bad.ward = &"nonexistent_ward"
	bad.reward_item = &"nonexistent_sword"
	var warnings := StudioData.validate_quest(bad)
	check(warnings.size() >= 3, "invalid quest reports missing id/title, unknown ward and unknown reward item")


func _test_create_and_duplicate_resources() -> void:
	_ensure_tmp()

	# New quest
	var q_path := TMP_DIR.path_join("new_quest.tres")
	var q := StudioData.make_new_quest(&"my_quest", "My Quest", &"cinder_ward")
	check(ResourceSaver.save(q, q_path) == OK, "saves new QuestData")
	var q_reloaded := ResourceLoader.load(q_path, "", ResourceLoader.CACHE_MODE_IGNORE) as QuestData
	check(q_reloaded != null and q_reloaded.id == &"my_quest" and q_reloaded.ward == &"cinder_ward",
		"reloaded QuestData preserves id and ward")

	# New lore
	var l_path := TMP_DIR.path_join("new_lore.tres")
	var l := StudioData.make_new_lore(&"my_note", "Note Title", "Cinder Ward")
	check(ResourceSaver.save(l, l_path) == OK, "saves new LoreData")
	var l_reloaded := ResourceLoader.load(l_path, "", ResourceLoader.CACHE_MODE_IGNORE) as LoreData
	check(l_reloaded != null and l_reloaded.title == "Note Title", "reloaded LoreData preserves title")

	# New collectable
	var c_path := TMP_DIR.path_join("new_col.tres")
	var c := StudioData.make_new_collectable(&"my_tag", "Brass Tag", &"cinder_ward")
	check(ResourceSaver.save(c, c_path) == OK, "saves new CollectableData")
	var c_reloaded := ResourceLoader.load(c_path, "", ResourceLoader.CACHE_MODE_IGNORE) as CollectableData
	check(c_reloaded != null and c_reloaded.id == &"my_tag", "reloaded CollectableData preserves id")

	# Duplicate equipment
	var item_copy_path := TMP_DIR.path_join("blade_copy.tres")
	var err := StudioData.duplicate_resource("res://data/items/ember_katana.tres", item_copy_path, &"blade_copy", "Blade Copy")
	check(err == OK, "duplicates EquipmentData cleanly")
	var item_reloaded := ResourceLoader.load(item_copy_path, "", ResourceLoader.CACHE_MODE_IGNORE) as EquipmentData
	check(item_reloaded != null and item_reloaded.id == &"blade_copy" and item_reloaded.display_name == "Blade Copy",
		"duplicated EquipmentData updates id and display_name")

	# Duplicate consumable
	var cons_copy_path := TMP_DIR.path_join("tonic_copy.tres")
	err = StudioData.duplicate_resource("res://data/consumables/ember_tonic.tres", cons_copy_path, &"tonic_copy", "Super Tonic")
	check(err == OK, "duplicates ConsumableData cleanly")
	var cons_reloaded := ResourceLoader.load(cons_copy_path, "", ResourceLoader.CACHE_MODE_IGNORE) as ConsumableData
	check(cons_reloaded != null and cons_reloaded.id == &"tonic_copy" and cons_reloaded.display_name == "Super Tonic",
		"duplicated ConsumableData updates id and display_name")


func _test_audio_catalogue() -> void:
	var tracks := StudioData.list_music_tracks()
	check(not tracks.is_empty(), "finds music tracks in assets/music or scenes")
	var sfx := StudioData.list_sfx_events()
	check(sfx.size() == Sfx.EVENTS.size(), "lists every Sfx.EVENTS entry (%d)" % sfx.size())
	var usages := StudioData.find_music_usages()
	check(not usages.is_empty(), "maps music tracks to scenes that reference them")


func _test_playtest_roundtrip() -> void:
	_ensure_tmp()
	var cfg_path := TMP_DIR.path_join("playtest.json")
	var config := {
		"unlocked": ["renji", "sakura", "kuro"],
		"pair": ["kuro", "sakura"],
		"level": 8,
		"credits": 750,
		"cleared_missions": ["cinder_ward", "ward7"],
		"quests_done": ["two_bowls"],
		"quests_active": ["thirty_two"],
		"marks": ["kuro_joined", "custom_test_mark"],
	}
	check(StudioData.write_playtest(config, cfg_path) == OK, "writes playtest override JSON")
	check(FileAccess.file_exists(cfg_path), "playtest JSON exists on disk")

	Party.start_over()
	var applied := Party.apply_playtest_file(cfg_path)
	check(applied, "Party.apply_playtest_file returns true when file exists")
	check(not FileAccess.file_exists(cfg_path), "playtest JSON is deleted after one-shot consumption")
	check(Party.unlocked.has(&"kuro") and Party.unlocked.has(&"sakura"), "playtest unlocked heroes")
	check(Party.pair == [&"kuro", &"sakura"], "playtest set active pair")
	check(Party.levels.get(&"renji", 1) == 8, "playtest set hero levels")
	check(Party.credits == 750, "playtest set credits")
	check(Party.cleared_missions.has(&"ward7"), "playtest set cleared missions")
	check(Party.quests_done.has(&"two_bowls"), "playtest set finished quests")
	check(Party.quests_active.has(&"thirty_two"), "playtest set active quests")
	check(Party.has_mark(&"custom_test_mark"), "playtest set marks")

	check(not Party.apply_playtest_file(cfg_path), "missing playtest file returns false safely")
	Party.start_over()


func _test_area_wizard() -> void:
	_ensure_tmp()
	var area_path := TMP_DIR.path_join("rooftop_garden.tscn")
	check(StudioData.create_side_area_scene("", &"cinder_ward", area_path) == ERR_INVALID_PARAMETER,
		"rejects empty area name")
	var err := StudioData.create_side_area_scene("Rooftop Garden", &"cinder_ward", area_path)
	check(err == OK, "creates starter side-area .tscn")

	var packed := ResourceLoader.load(area_path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	check(packed != null, "generated side area reloads cleanly as PackedScene")
	if packed:
		var inst := packed.instantiate()
		check(inst.get_node_or_null("CameraBounds") is StageBounds, "generated area has StageBounds")
		check(inst.get_node_or_null("Level/Floor") is SolidBlock, "generated area has a floor SolidBlock")
		var door := inst.get_node_or_null("Doors/ExitDoor") as WardDoor
		check(door != null and door.ward == &"cinder_ward",
			"generated area has return WardDoor wired to parent ward")
		inst.free()


func _test_stage_palette() -> void:
	check(StudioData.PALETTE_ITEMS.size() >= 8, "Stage Palette defines starter building blocks")
	for item: Dictionary in StudioData.PALETTE_ITEMS:
		var node := StudioData.make_palette_node(StringName(item.id), Vector2(120, -40))
		check(node is Node2D and node.position == Vector2(120, -40),
			"Stage Palette creates %s at target position" % item.label)
		if node:
			node.free()
	check(StudioData.make_palette_node(&"definitely_invalid_id", Vector2.ZERO) == null,
		"Stage Palette returns null for unknown id")


func _ensure_tmp() -> void:
	DirAccess.make_dir_recursive_absolute(TMP_DIR)


func _cleanup_tmp() -> void:
	var d := DirAccess.open(TMP_DIR)
	if d == null:
		return
	d.list_dir_begin()
	var fn := d.get_next()
	while fn != "":
		if not d.current_is_dir():
			d.remove(fn)
		fn = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(TMP_DIR)
