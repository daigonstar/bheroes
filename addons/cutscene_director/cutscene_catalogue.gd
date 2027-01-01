@tool
class_name CutsceneCatalogue
extends RefCounted
## Discovers every cutscene node across the project and lists all available
## assets (music tracks, sound effects, character sheets, animations, speakers
## and films) so the Cutscene Director can populate dropdowns automatically.

const MUSIC_SCRIPT := preload("res://scripts/core/music.gd")
const SFX_SCRIPT := preload("res://scripts/core/sfx.gd")

const SCENE_DIRS := [
	"res://scenes/levels",
	"res://scenes/areas",
	"res://scenes/hub",
	"res://scenes/story",
]

## Script filename -> cutscene kind label shown in the browser.
const CUTSCENE_SCRIPTS := {
	"story_scene.gd": "StoryScene",
	"hub_scene.gd": "HubScene",
	"chiyo_meeting.gd": "ChiyoMeeting",
	"story_film.gd": "StoryFilm",
	"film_shot.gd": "FilmShot",
	"memory_scene.gd": "MemoryScene",
	"dojo_memory.gd": "MemoryScene",
	"chiyo_memory.gd": "MemoryScene",
	"chiyo_goodbye.gd": "MemoryScene",
	"crossing_broadcast.gd": "MemoryScene",
	"archon_escort.gd": "BossFight",
	"choir_trap.gd": "BossFight",
	"clinic_director_fight.gd": "BossFight",
	"ignis_duel.gd": "BossFight",
	"relay_captain_fight.gd": "BossFight",
	"shepherd_fight.gd": "BossFight",
	"tailor_fight.gd": "BossFight",
	"tam_fight.gd": "BossFight",
	"ten_fight.gd": "BossFight",
}

## Properties on cutscene nodes that are PackedStringArray but NOT dialogue/direction tracks.
const NON_TRACK_PROPS := ["more_textures", "people", "needs_marks", "weakness_hint", "hints"]

static var _anim_cache := {}


## Clears cached animation lists (call when refreshing assets in the editor).
static func clear_cache() -> void:
	_anim_cache.clear()


## Scans all story, level, area and hub scenes and returns descriptors for every
## editable cutscene node.
static func scan_cutscenes() -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	for dir_path: String in SCENE_DIRS:
		var dir := DirAccess.open(dir_path)
		if dir == null:
			continue
		var files := dir.get_files()
		files.sort()
		for file: String in files:
			if not file.ends_with(".tscn"):
				continue
			var scene_path := dir_path.path_join(file)
			_scan_scene(scene_path, results)
	return results


static func _scan_scene(scene_path: String, out: Array[Dictionary]) -> void:
	var packed := ResourceLoader.load(scene_path, "PackedScene") as PackedScene
	if packed == null:
		return
	var state := packed.get_state()
	var scene_label := scene_path.get_file().get_basename().replace("_", " ").capitalize()

	for i in state.get_node_count():
		var kind := _node_kind(state, i)
		if kind == "":
			continue
		var tracks := _tracks_from_state(state, i, kind)
		out.append({
			"scene_path": scene_path,
			"scene_label": scene_label,
			"node_path": String(state.get_node_path(i)),
			"node_name": String(state.get_node_name(i)),
			"kind": kind,
			"tracks": tracks,
		})


static func _node_kind(state: SceneState, node_idx: int) -> String:
	for p in state.get_node_property_count(node_idx):
		if state.get_node_property_name(node_idx, p) == &"script":
			var scr: Variant = state.get_node_property_value(node_idx, p)
			if scr is Script:
				var file := (scr as Script).resource_path.get_file()
				if CUTSCENE_SCRIPTS.has(file):
					return CUTSCENE_SCRIPTS[file]
	# Also detect instanced StoryScene / StoryFilm scenes (e.g. astrella_glad.tscn).
	var inst := state.get_node_instance(node_idx)
	if inst != null:
		var inst_path := inst.resource_path
		if inst_path.begins_with("res://scenes/story/"):
			var inner := inst.get_state()
			if inner.get_node_count() > 0:
				return _node_kind(inner, 0)
	return ""


static func _tracks_from_state(state: SceneState, node_idx: int, kind: String) -> PackedStringArray:
	var tracks := PackedStringArray()
	if kind in ["StoryScene", "HubScene", "ChiyoMeeting"]:
		tracks.append("lines")
		for p in state.get_node_property_count(node_idx):
			if state.get_node_property_name(node_idx, p) == &"extra_lines":
				tracks.append("extra_lines")
		return tracks
	if kind == "FilmShot":
		return PackedStringArray(["lines"])
	if kind == "StoryFilm":
		return PackedStringArray()
	for p in state.get_node_property_count(node_idx):
		var prop := String(state.get_node_property_name(node_idx, p))
		if prop in NON_TRACK_PROPS:
			continue
		var val: Variant = state.get_node_property_value(node_idx, p)
		if val is PackedStringArray:
			tracks.append(prop)
	return tracks


## Returns all editable PackedStringArray cutscene track names on a live node.
static func tracks_for_node(node: Node) -> PackedStringArray:
	var tracks := PackedStringArray()
	if node == null:
		return tracks
	if node is StoryScene:
		tracks.append("lines")
		tracks.append("extra_lines")
		return tracks
	if node is FilmShot:
		return PackedStringArray(["lines"])
	if node is StoryFilm:
		return PackedStringArray()
	for prop: Dictionary in node.get_property_list():
		if (int(prop.usage) & PROPERTY_USAGE_EDITOR) == 0:
			continue
		if int(prop.type) != TYPE_PACKED_STRING_ARRAY:
			continue
		var prop_name := String(prop.name)
		if prop_name in NON_TRACK_PROPS:
			continue
		tracks.append(prop_name)
	return tracks


## Returns the cutscene kind label for a live node, or "" if not a cutscene node.
static func kind_for_node(node: Node) -> String:
	if node == null:
		return ""
	var scr := node.get_script() as Script
	if scr != null:
		var file := scr.resource_path.get_file()
		if CUTSCENE_SCRIPTS.has(file):
			return CUTSCENE_SCRIPTS[file]
	if node is StoryScene:
		return "StoryScene"
	if node is StoryFilm:
		return "StoryFilm"
	if node is FilmShot:
		return "FilmShot"
	if node is MemoryScene:
		return "MemoryScene"
	return ""


## Lists all music track names from assets/music/ and Music.BORROWED.
static func list_music_tracks() -> PackedStringArray:
	var found := {}
	var dir := DirAccess.open(MUSIC_SCRIPT.FOLDER)
	if dir != null:
		for file: String in dir.get_files():
			if file.ends_with(".import"):
				continue
			var ext := file.get_extension().to_lower()
			if ext in MUSIC_SCRIPT.EXTENSIONS:
				found[file.get_basename()] = true
	for key: StringName in MUSIC_SCRIPT.BORROWED:
		found[String(key)] = true
	var out := PackedStringArray(found.keys())
	out.sort()
	return out


## Lists all sound effect event names from Sfx.EVENTS.
static func list_sfx_events() -> PackedStringArray:
	var out := PackedStringArray()
	for key: StringName in SFX_SCRIPT.EVENTS:
		out.append(String(key))
	out.sort()
	return out


## Lists all character sheet folder names containing anims.json.
static func list_sheets() -> PackedStringArray:
	var found := {}
	for base_dir: String in StoryScene.SHEET_DIRS:
		var dir := DirAccess.open(base_dir)
		if dir == null:
			continue
		for sub: String in dir.get_directories():
			if FileAccess.file_exists(base_dir.path_join(sub).path_join("anims.json")):
				found[sub] = true
	var out := PackedStringArray(found.keys())
	out.sort()
	return out


## Returns all animation names for `sheet_name` (merging `<sheet>_hub` if it exists,
## matching StoryScene._act()).
static func animations_for_sheet(sheet_name: String) -> PackedStringArray:
	if sheet_name == "":
		return PackedStringArray()
	if _anim_cache.has(sheet_name):
		return _anim_cache[sheet_name]
	var found := {}
	for candidate: String in [sheet_name, sheet_name + "_hub"]:
		var path := StoryScene.sheet_path(candidate)
		if path == "":
			continue
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary and data.has("animations") and data["animations"] is Dictionary:
			for anim_name: String in data["animations"]:
				found[anim_name] = true
	var out := PackedStringArray(found.keys())
	out.sort()
	_anim_cache[sheet_name] = out
	return out


## Lists all StoryFilm scene names in scenes/story/.
static func list_films() -> PackedStringArray:
	var out := PackedStringArray()
	var dir := DirAccess.open("res://scenes/story")
	if dir == null:
		return out
	for file: String in dir.get_files():
		if not file.ends_with(".tscn"):
			continue
		var path := "res://scenes/story".path_join(file)
		var packed := ResourceLoader.load(path, "PackedScene") as PackedScene
		if packed == null:
			continue
		var state := packed.get_state()
		if state.get_node_count() > 0 and _node_kind(state, 0) == "StoryFilm":
			out.append(file.get_basename())
	out.sort()
	return out


## Lists all known speaker names from StoryCaption.COLORS.
static func list_speakers() -> PackedStringArray:
	var out := PackedStringArray()
	for speaker: String in CutsceneModel.CAPTION_SCRIPT.COLORS:
		out.append(speaker)
	out.sort()
	return out


## Finds the audio stream for a sound effect event (custom file or placeholder)
## so the Cutscene Director can preview it in the editor.
static func find_sfx_stream(event: StringName) -> AudioStream:
	for base: String in [SFX_SCRIPT.DIR, SFX_SCRIPT.PLACEHOLDER_DIR]:
		for ext: String in SFX_SCRIPT.EXTENSIONS:
			var path := "%s%s.%s" % [base, event, ext]
			if ResourceLoader.exists(path):
				return ResourceLoader.load(path) as AudioStream
	return null


## Finds the audio stream for a music track for editor preview.
static func find_music_stream(track: StringName) -> AudioStream:
	for ext: String in MUSIC_SCRIPT.EXTENSIONS:
		var path := "%s%s.%s" % [MUSIC_SCRIPT.FOLDER, track, ext]
		if ResourceLoader.exists(path):
			return ResourceLoader.load(path) as AudioStream
	if MUSIC_SCRIPT.BORROWED.has(track):
		return find_music_stream(MUSIC_SCRIPT.BORROWED[track])
	return null


## Returns the hub NPC actor names already on stage when editing a HubScene.
static func room_actors_for_node(node: Node) -> Array[String]:
	var actors: Array[String] = []
	if not (node is HubScene):
		return actors
	var root := node.owner if node.owner else node.get_tree().edited_scene_root
	if root == null:
		return actors
	var people := root.get_node_or_null(^"People")
	if people == null:
		return actors
	for child in people.get_children():
		var who := String(child.name)
		var mapped: Variant = HubScene.NODES.find_key(NodePath(who))
		actors.append(String(mapped) if mapped else who.to_upper())
	return actors
