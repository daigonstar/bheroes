extends Node
## Tests the Cutscene Director's model, parser, serialiser, validator and
## project-wide catalogue without needing the Godot editor UI.

var failures: Array[String] = []


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func _ready() -> void:
	_test_dialogue_roundtrip()
	_test_direction_roundtrip()
	_test_conditions_and_meanwhile()
	_test_film_person_roundtrip()
	_test_validation()
	_test_catalogue()
	_test_all_project_cutscenes_roundtrip()
	print("cutscene_director_test: %d failure(s)" % failures.size())
	get_tree().quit(1 if failures.size() > 0 else 0)


func _test_dialogue_roundtrip() -> void:
	var simple := CutsceneModel.parse_entry("RENJI: Boots were wet.")
	check(simple.kind == "dialogue", "dialogue parsed as dialogue")
	check(simple.speaker == "RENJI", "dialogue speaker extracted")
	check(not simple.comm, "normal dialogue is not comm")
	check(simple.text == "Boots were wet.", "dialogue text extracted")
	check(CutsceneModel.format_entry(simple) == "RENJI: Boots were wet.", "simple dialogue round-trips")

	var comm := CutsceneModel.parse_entry("LANTERN (COMM): Good evening, Renji.")
	check(comm.speaker == "LANTERN" and comm.comm, "comm speaker extracted")
	check(CutsceneModel.format_entry(comm) == "LANTERN (COMM): Good evening, Renji.", "comm dialogue round-trips")

	var alt := CutsceneModel.parse_entry("SAKURA: Is that a garden? | RENJI: Somebody's growing tomatoes.")
	check(alt.fallbacks.size() == 1 and alt.fallbacks[0].sep == " | ", "single-bar fallback parsed")
	check(alt.fallbacks[0].speaker == "RENJI", "fallback speaker extracted")
	check(CutsceneModel.format_entry(alt) == "SAKURA: Is that a garden? | RENJI: Somebody's growing tomatoes.",
		"single-bar fallback round-trips")

	var pair := CutsceneModel.parse_entry("RENJI: How many. || SAKURA: How many? || VOLT: Nine.")
	check(pair.fallbacks.size() == 2 and pair.fallbacks[0].sep == " || ", "double-bar pair options parsed")
	check(CutsceneModel.format_entry(pair) == "RENJI: How many. || SAKURA: How many? || VOLT: Nine.",
		"double-bar pair options round-trip")


func _test_direction_roundtrip() -> void:
	var cases := [
		"@cast RENJI renji -120",
		"@cast KURO kuro 300 -40 victory left",
		"@walk RENJI 300 80",
		"@walk KURO 120",
		"@act RENJI comm",
		"@face KURO left",
		"@face KURO right",
		"@drop KURO 300 -40",
		"@leap KURO 480 -300 0.8",
		"@fly VOLT 380 -120 0.7",
		"@gone KURO",
		"@clear 900",
		"@camera 760 -330 0",
		"@camera hero",
		"@follow CHIYO",
		"@fade in 1.6",
		"@fade out 0.5",
		"@hide hero",
		"@hero 300",
		"@hero 130 left",
		"@wait 0.9",
		"@sound van_crash",
		"@music hub",
		"@shake 3 0.4",
		"@mark kuro_joined",
		"@join sakura",
		"@film prologue",
		"@cue beam",
	]
	for raw: String in cases:
		var parsed := CutsceneModel.parse_entry(raw)
		check(parsed.kind == "direction", "parsed direction: %s" % raw)
		var formatted := CutsceneModel.format_entry(parsed)
		var reparsed := CutsceneModel.parse_entry(formatted)
		check(CutsceneModel.format_entry(reparsed) == formatted, "direction idempotent: %s -> %s" % [raw, formatted])
		check(_semantically_same_direction(raw, formatted), "direction preserves meaning: %s -> %s" % [raw, formatted])


func _test_conditions_and_meanwhile() -> void:
	var cond := CutsceneModel.parse_entry("?thirty_two !astrella_kuro_glad KURO: ...I think that she means it kindly.")
	check(cond.conditions == ["?thirty_two", "!astrella_kuro_glad"], "multiple conditions extracted")
	check(cond.speaker == "KURO", "speaker extracted after conditions")
	check(CutsceneModel.format_entry(cond) == "?thirty_two !astrella_kuro_glad KURO: ...I think that she means it kindly.",
		"conditioned dialogue round-trips")

	var cam := CutsceneModel.parse_entry("?thirty_two @camera+ 240 0 6")
	check(cam.conditions == ["?thirty_two"], "condition extracted on direction")
	check(cam.verb == "camera" and cam.meanwhile, "meanwhile flag extracted")
	check(is_equal_approx(cam.x, 240.0) and is_equal_approx(cam.y, 0.0) and is_equal_approx(cam.seconds, 6.0),
		"camera coordinates parsed")
	check(CutsceneModel.format_entry(cam) == "?thirty_two @camera+ 240 0 6", "conditioned meanwhile camera round-trips")


func _test_film_person_roundtrip() -> void:
	var p := CutsceneModel.parse_film_person("hollow idle 1.5 0 -1 left")
	check(p.sheet == "hollow" and p.anim == "idle" and p.left, "film person fields parsed")
	check(is_equal_approx(p.x, 1.5) and is_equal_approx(p.y, 0.0) and is_equal_approx(p.z, -1.0), "film person coords parsed")
	check(CutsceneModel.format_film_person(p) == "hollow idle 1.5 0 -1 left", "film person round-trips")


func _test_validation() -> void:
	var good := PackedStringArray([
		"@cast RENJI renji 0",
		"@act RENJI idle",
		"@music hub",
		"@sound jump",
		"RENJI: Short line.",
	])
	check(CutsceneModel.validate(good).is_empty(), "valid cutscene produces no warnings")

	var bad := PackedStringArray([
		"@act RENJI idle",
		"@cast GHOST nonexistent_sheet 0",
		"@sound nonexistent_sound_xyz",
		"@film nonexistent_film_xyz",
		"RENJI: " + "wide words ".repeat(18),
	])
	var warnings := CutsceneModel.validate(bad)
	check(warnings.size() >= 5, "invalid cutscene catches all five issues (got %d)" % warnings.size())

	var actors := CutsceneModel.actors_before(PackedStringArray(["@cast RENJI renji 0", "@act RENJI idle"]), 1)
	check(actors.get("RENJI", "") == "renji", "actors_before tracks cast sheet")


func _test_catalogue() -> void:
	var cutscenes := CutsceneCatalogue.scan_cutscenes()
	check(cutscenes.size() >= 10, "catalogue finds project cutscenes (found %d)" % cutscenes.size())
	var has_cinder_opening := cutscenes.any(func(c: Dictionary) -> bool:
		return c.scene_path.ends_with("cinder_ward.tscn") and c.node_name == "Opening")
	check(has_cinder_opening, "catalogue finds Cinder Ward Opening")
	var has_prologue := cutscenes.any(func(c: Dictionary) -> bool:
		return c.scene_path.ends_with("prologue.tscn") and c.kind == "StoryFilm")
	check(has_prologue, "catalogue finds Prologue StoryFilm")

	var tracks := CutsceneCatalogue.list_music_tracks()
	check(tracks.size() > 5, "catalogue lists music tracks (found %d)" % tracks.size())
	var sfx := CutsceneCatalogue.list_sfx_events()
	check(sfx.has("jump") and sfx.has("van_crash"), "catalogue lists Sfx events")
	var sheets := CutsceneCatalogue.list_sheets()
	check(sheets.has("renji") and sheets.has("sakura"), "catalogue lists character sheets")
	var anims := CutsceneCatalogue.animations_for_sheet("renji")
	check(anims.has("idle") and anims.has("run"), "catalogue reads animations from anims.json")
	var films := CutsceneCatalogue.list_films()
	check(films.has("prologue"), "catalogue finds prologue film")


func _test_all_project_cutscenes_roundtrip() -> void:
	var checked := 0
	for item: Dictionary in CutsceneCatalogue.scan_cutscenes():
		var packed := load(item.scene_path) as PackedScene
		if packed == null:
			continue
		var state := packed.get_state()
		for i in state.get_node_count():
			if String(state.get_node_path(i)) != item.node_path:
				continue
			for p in state.get_node_property_count(i):
				var prop := String(state.get_node_property_name(i, p))
				if not item.tracks.has(prop):
					continue
				var val: Variant = state.get_node_property_value(i, p)
				if not val is PackedStringArray:
					continue
				for raw: String in val:
					checked += 1
					var parsed := CutsceneModel.parse_entry(raw)
					var out := CutsceneModel.format_entry(parsed)
					if parsed.kind == "dialogue":
						if out != raw:
							check(false, "dialogue round-trip mismatch in %s.%s: '%s' -> '%s'" % [item.node_name, prop, raw, out])
					elif parsed.kind == "direction":
						if not _semantically_same_direction(raw, out):
							check(false, "direction round-trip mismatch in %s.%s: '%s' -> '%s'" % [item.node_name, prop, raw, out])
	check(checked > 200, "round-tripped all real cutscene entries (%d checked)" % checked)


func _semantically_same_direction(a: String, b: String) -> bool:
	var pa := CutsceneModel.parse_entry(a)
	var pb := CutsceneModel.parse_entry(b)
	if pa.conditions != pb.conditions or pa.verb != pb.verb or pa.meanwhile != pb.meanwhile:
		return false
	for key: String in pa:
		if key in ["raw", "has_y", "has_speed", "has_distance", "has_seconds"]:
			continue
		var va: Variant = pa[key]
		var vb: Variant = pb.get(key)
		if va is float and vb is float:
			if not is_equal_approx(va, vb):
				return false
		elif va != vb:
			return false
	return true
