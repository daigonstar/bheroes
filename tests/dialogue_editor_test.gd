extends Node
## Tests the Dialogue Editor's catalog: scanning every dialogue source in the
## game, filtering, caption-box fit checks, and saving edits back to .tscn and
## .tres files without corrupting surrounding data.

const TMP_DIR := "user://dialogue_editor_test_tmp"

var failures := 0


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures += 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_scan_all_sources()
	_test_friendly_names()
	_test_filters_and_fit_check()
	_test_save_scene_roundtrip()
	_test_save_hub_talk_roundtrip()
	_test_save_quest_roundtrip()
	_test_edge_cases()
	_cleanup_tmp()
	print("dialogue_editor_test: %s" % ("all good" if failures == 0 else "%d failed" % failures))
	get_tree().quit(1 if failures else 0)


func _test_friendly_names() -> void:
	check(DialogueCatalog.friendly_category("levels") == "Main Wards", "levels maps to Main Wards")
	check(DialogueCatalog.friendly_category("hub_talks") == "Bunker Conversations", "hub_talks maps to Bunker Conversations")
	check(DialogueCatalog.friendly_category("quests") == "Quest Arrivals", "quests maps to Quest Arrivals")
	check(DialogueCatalog.humanise_identifier("ward7") == "Ward 7", "humanises ward7 to Ward 7")
	check(DialogueCatalog.humanise_identifier("dock19") == "Dock 19", "humanises dock19 to Dock 19")
	check(DialogueCatalog.humanise_identifier("LedgeTalk") == "Ledge Talk", "humanises PascalCase node names")
	check(DialogueCatalog.humanise_identifier("cinder_ward") == "Cinder Ward", "humanises snake_case names")

	var preview := DialogueCatalog.preview_of(PackedStringArray(["@fade in 1", "LANTERN (COMM): Good evening, Renji."]))
	check(preview == "Good evening, Renji.", "preview skips @ directions and speaker prefix")

	var hub_entries := DialogueCatalog.collect_hub_talks("res://data/hub/lantern.tres")
	check(not hub_entries.is_empty() and hub_entries[0].friendly_file == "Lantern",
		"hub talk file uses character name")
	check(not hub_entries.is_empty() and hub_entries[0].friendly_name.begins_with("After Cinder Ward"),
		"hub talk entry uses readable milestone name (%s)" % (hub_entries[0].friendly_name if not hub_entries.is_empty() else ""))

	var quest_entries := DialogueCatalog.collect_quest("res://data/quests/good_morning_nine.tres")
	check(not quest_entries.is_empty() and quest_entries[0].friendly_file == "Good Morning, Nine",
		"quest entry uses real quest title")
	check(not quest_entries.is_empty() and quest_entries[0].friendly_name == "Arriving at Start",
		"quest arrive_start uses friendly name")

	var scene_entries := DialogueCatalog.collect_scene("res://scenes/levels/cinder_ward.tscn")
	var opening := scene_entries.filter(func(e: DialogueCatalog.Entry) -> bool: return e.node_name == "Opening")
	check(not opening.is_empty() and (opening[0] as DialogueCatalog.Entry).friendly_file == "Cinder Ward",
		"scene entry uses friendly ward name")
	check(not opening.is_empty() and (opening[0] as DialogueCatalog.Entry).friendly_name == "Opening",
		"scene entry omits redundant .lines suffix")

	var matched := DialogueCatalog.filter_entries(quest_entries, "Arriving at Start")
	check(matched.size() == 1, "search matches friendly conversation names")


func _test_scan_all_sources() -> void:
	var entries := DialogueCatalog.collect_all()
	var total_lines := 0
	var has_scene := false
	var has_hub_talk := false
	var has_quest := false
	var has_script := false
	var has_non_dialogue := false

	for e in entries:
		total_lines += e.lines.size()
		match e.kind:
			"scene":
				has_scene = true
				if e.property in [&"more_textures", &"people", &"routine", &"crouch_frames"]:
					has_non_dialogue = true
			"hub_talk":
				has_hub_talk = true
			"quest":
				has_quest = true
			"script":
				has_script = true

	check(has_scene, "scan finds scene dialogue (.tscn)")
	check(has_hub_talk, "scan finds hub talk resources (data/hub/*.tres)")
	check(has_quest, "scan finds quest arrival dialogue (data/quests/*.tres)")
	check(has_script, "scan finds hardcoded script dialogue (scripts/*.gd)")
	check(not has_non_dialogue, "scan skips non-dialogue arrays (more_textures, people, routine)")
	check(total_lines > 1000, "scan finds over 1000 dialogue lines (%d)" % total_lines)

	var lantern_entries := entries.filter(func(e: DialogueCatalog.Entry) -> bool:
		return e.path == "res://data/hub/lantern.tres")
	check(lantern_entries.size() >= 10, "hub talk resource expands first, lines and more entries")

	var script_entries := entries.filter(func(e: DialogueCatalog.Entry) -> bool:
		return e.kind == "script")
	check(script_entries.all(func(e: DialogueCatalog.Entry) -> bool:
		return not e.editable and e.script_line > 0), "script entries are read-only with line numbers")

	# HubStation Title-Case & narration dialogue in safehouse.tscn
	var hub_station_lantern := entries.filter(func(e: DialogueCatalog.Entry) -> bool:
		return e.path == "res://scenes/hub/safehouse.tscn" and e.node_path == "Stations/Lantern" and e.property == &"lines")
	check(hub_station_lantern.size() == 1, "scan finds Title-Case HubStation dialogue (Stations/Lantern)")

	var drinks_gift := entries.filter(func(e: DialogueCatalog.Entry) -> bool:
		return e.path == "res://scenes/hub/safehouse.tscn" and e.node_path == "Stations/DrinksMachine" and e.property == &"gift_lines")
	check(drinks_gift.size() == 1, "scan finds narration-only HubStation dialogue (DrinksMachine.gift_lines)")

	# Single-string Hollow mutters (line = "...")
	var hollow_lines := entries.filter(func(e: DialogueCatalog.Entry) -> bool:
		return e.path == "res://scenes/areas/cinder_gate_steps.tscn" and e.property == &"line")
	check(hollow_lines.size() >= 10, "scan finds single-string Hollow mutters in scenes (%d)" % hollow_lines.size())

	# In-stage and hub cutscenes are tagged and included in the "story" (Cutscenes & Films) filter
	var cutscenes := DialogueCatalog.filter_entries(entries, "", "", "story")
	var has_cinder_opening := cutscenes.any(func(e: DialogueCatalog.Entry) -> bool:
		return e.path == "res://scenes/levels/cinder_ward.tscn" and e.node_name == "Opening")
	var has_hub_arrival := cutscenes.any(func(e: DialogueCatalog.Entry) -> bool:
		return e.path == "res://scenes/hub/safehouse.tscn" and e.node_name == "Arrival")
	check(has_cinder_opening, "Cutscenes & Films filter includes Cinder Ward Opening cutscene")
	check(has_hub_arrival, "Cutscenes & Films filter includes Safehouse Arrival cutscene")

	# Single-string scene property round-trip save
	_test_save_single_line_roundtrip()


func _test_save_single_line_roundtrip() -> void:
	_ensure_tmp()
	var tmp_scene := TMP_DIR.path_join("hollow_copy.tscn")
	var src := FileAccess.get_file_as_string("res://scenes/areas/cinder_gate_steps.tscn")
	var f := FileAccess.open(tmp_scene, FileAccess.WRITE)
	f.store_string(src)
	f.close()

	var entries := DialogueCatalog.collect_scene(tmp_scene).filter(func(e: DialogueCatalog.Entry) -> bool:
		return e.property == &"line")
	check(not entries.is_empty(), "collect_scene finds Hollow line entry in copy")
	if entries.is_empty():
		return
	var target: DialogueCatalog.Entry = entries[0]
	var err := DialogueCatalog.save_entry(target, PackedStringArray(["—edited hollow line—"]))
	check(err == OK, "save_entry succeeds on single-string scene property")
	var reloaded := DialogueCatalog.collect_scene(tmp_scene).filter(func(e: DialogueCatalog.Entry) -> bool:
		return e.node_path == target.node_path and e.property == &"line")
	check(reloaded.size() == 1 and (reloaded[0] as DialogueCatalog.Entry).lines == PackedStringArray(["—edited hollow line—"]),
		"edited single-string Hollow line persisted")


func _test_filters_and_fit_check() -> void:
	var a := DialogueCatalog.Entry.new()
	a.kind = "scene"
	a.category = "levels"
	a.path = "res://scenes/levels/cinder_ward.tscn"
	a.file_label = "cinder_ward.tscn"
	a.location = "Stage/Story/Opening.lines"
	a.lines = PackedStringArray([
		"@fade in 1.0",
		"RENJI: Boots were wet.",
		"!thirty_two KURO: Short line.",
	])

	var b := DialogueCatalog.Entry.new()
	b.kind = "hub_talk"
	b.category = "hub_talks"
	b.path = "res://data/hub/lantern.tres"
	b.file_label = "lantern.tres"
	b.location = "cinder_ward.first"
	b.lines = PackedStringArray([
		"Lantern: " + "very long words ".repeat(14),
		"SAKURA: Hi! | RENJI: " + "too wide text ".repeat(14),
	])

	var sample: Array[DialogueCatalog.Entry] = [a, b]

	check(DialogueCatalog.line_fits("@fade in 1.0"), "stage directions always count as fitting")
	check(DialogueCatalog.line_fits("!thirty_two KURO: Short line."), "short conditioned line fits")
	check(not DialogueCatalog.line_fits(b.lines[0]), "overlong line is flagged as not fitting")
	check(not DialogueCatalog.line_fits(b.lines[1]), "overlong fallback variant after | is flagged")

	var speakers := DialogueCatalog.speakers_in(sample)
	check(speakers.has("RENJI") and speakers.has("KURO") and speakers.has("LANTERN") and speakers.has("SAKURA"),
		"speakers_in extracts normalised speaker names across variants")

	check(DialogueCatalog.filter_entries(sample, "boots").size() == 1, "query filter matches dialogue text")
	check(DialogueCatalog.filter_entries(sample, "", "LANTERN").size() == 1, "speaker filter matches case-insensitively")
	check(DialogueCatalog.filter_entries(sample, "", "", "levels").size() == 1, "category filter matches")
	check(DialogueCatalog.filter_entries(sample, "", "", "", true).size() == 1, "overflow filter keeps only too-long entries")


func _test_save_scene_roundtrip() -> void:
	_ensure_tmp()
	var tmp_scene := TMP_DIR.path_join("sample_scene.tscn")
	var src := FileAccess.get_file_as_string("res://scenes/story/sakura_joins.tscn")
	var f := FileAccess.open(tmp_scene, FileAccess.WRITE)
	f.store_string(src)
	f.close()

	var entries := DialogueCatalog.collect_scene(tmp_scene)
	check(entries.size() == 1, "collect_scene finds the StoryScene entry in copy")
	if entries.is_empty():
		return

	var entry := entries[0]
	var original_count := entry.lines.size()
	var updated := entry.lines.duplicate()
	updated[5] = "RENJI: \"Quoted\" turret line \\ test."
	updated.append("SAKURA: Added line at the end.")

	var err := DialogueCatalog.save_entry(entry, updated)
	check(err == OK, "save_entry succeeds on .tscn copy")

	var reloaded := ResourceLoader.load(tmp_scene, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	check(reloaded != null, "edited .tscn reloads cleanly as a PackedScene")
	if reloaded:
		var reloaded_entries := DialogueCatalog.collect_scene(tmp_scene)
		check(reloaded_entries.size() == 1, "reloaded .tscn still has one dialogue entry")
		if not reloaded_entries.is_empty():
			var rl := reloaded_entries[0].lines
			check(rl.size() == original_count + 1, "added line persisted in .tscn")
			check(rl[5] == "RENJI: \"Quoted\" turret line \\ test.", "escaped quotes and backslash round-tripped in .tscn")
			check(rl[rl.size() - 1] == "SAKURA: Added line at the end.", "appended line matches")
		var st := reloaded.get_state()
		var kept_mark := false
		for p in st.get_node_property_count(0):
			if st.get_node_property_name(0, p) == &"mark_id":
				kept_mark = String(st.get_node_property_value(0, p)) != ""
		check(kept_mark, "unrelated node properties in .tscn remain untouched")


func _test_save_hub_talk_roundtrip() -> void:
	_ensure_tmp()
	var tmp_hub := TMP_DIR.path_join("lantern_copy.tres")
	var src := FileAccess.get_file_as_string("res://data/hub/lantern.tres")
	var f := FileAccess.open(tmp_hub, FileAccess.WRITE)
	f.store_string(src)
	f.close()

	var entries := DialogueCatalog.collect_hub_talks(tmp_hub)
	var more_entries := entries.filter(func(e: DialogueCatalog.Entry) -> bool:
		return e.property == &"more" and e.more_index == 0)
	check(not more_entries.is_empty(), "collect_hub_talks finds a 'more' entry")
	if more_entries.is_empty():
		return

	var target: DialogueCatalog.Entry = more_entries[0]
	var new_lines := PackedStringArray(["Lantern: Edited hub remark.", "Renji: Still fine."])
	var err := DialogueCatalog.save_entry(target, new_lines)
	check(err == OK, "save_entry succeeds on HubTalks .tres copy")

	var reloaded := ResourceLoader.load(tmp_hub, "", ResourceLoader.CACHE_MODE_IGNORE) as HubTalks
	check(reloaded != null, "edited HubTalks .tres reloads cleanly")
	if reloaded:
		check(reloaded.talks[target.talk_index].more[0] == new_lines, "edited HubTalk.more[0] persisted")
		check(not reloaded.talks[target.talk_index].first.is_empty(), "sibling HubTalk.first remained intact")


func _test_save_quest_roundtrip() -> void:
	_ensure_tmp()
	var tmp_quest := TMP_DIR.path_join("quest_copy.tres")
	var src := FileAccess.get_file_as_string("res://data/quests/good_morning_nine.tres")
	var f := FileAccess.open(tmp_quest, FileAccess.WRITE)
	f.store_string(src)
	f.close()

	var entries := DialogueCatalog.collect_quest(tmp_quest)
	check(entries.size() == 2, "collect_quest finds arrive_start and arrive_halfway")
	if entries.is_empty():
		return

	var target := entries[0]
	var new_lines := PackedStringArray(["VOLT: Edited arrival line."])
	var err := DialogueCatalog.save_entry(target, new_lines)
	check(err == OK, "save_entry succeeds on QuestData .tres copy")

	var reloaded := ResourceLoader.load(tmp_quest, "", ResourceLoader.CACHE_MODE_IGNORE) as QuestData
	check(reloaded != null, "edited QuestData .tres reloads cleanly")
	if reloaded:
		check(reloaded.arrive_start == new_lines, "edited QuestData.arrive_start persisted")
		check(reloaded.title == "Good Morning, Nine", "unrelated QuestData fields remained intact")


func _test_edge_cases() -> void:
	var ro := DialogueCatalog.Entry.new()
	ro.kind = "script"
	ro.editable = false
	ro.path = "res://scripts/enemies/clinic_director_fight.gd"
	check(DialogueCatalog.save_entry(ro, PackedStringArray(["SHIRANE: No."])) == ERR_UNAVAILABLE,
		"saving a read-only script entry returns ERR_UNAVAILABLE")

	var missing := DialogueCatalog.Entry.new()
	missing.kind = "scene"
	missing.editable = true
	missing.path = "user://definitely_does_not_exist_12345.tscn"
	check(DialogueCatalog.save_entry(missing, PackedStringArray(["RENJI: Hi."])) == ERR_FILE_NOT_FOUND,
		"saving to a missing path returns ERR_FILE_NOT_FOUND")

	check(DialogueCatalog.collect_scene("user://definitely_does_not_exist_12345.tscn").is_empty(),
		"collect_scene handles missing files gracefully")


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
