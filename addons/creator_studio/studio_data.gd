@tool
class_name StudioData
extends RefCounted
## Headless-testable data layer for Creator Studio:
##   - Lists, creates, duplicates and validates QuestData, LoreData,
##     CollectableData, EquipmentData, ConsumableData and HeroData.
##   - Discovers music tracks, SFX events and scene music references.
##   - Writes one-shot playtest override JSON for "Play From Here".
##   - Generates clean starter side-area scenes and Stage Palette nodes.

const QUESTS_DIR := "res://data/quests"
const LORE_DIR := "res://data/lore"
const COLLECTABLES_DIR := "res://data/collectables"
const ITEMS_DIR := "res://data/items"
const CONSUMABLES_DIR := "res://data/consumables"
const HEROES_DIR := "res://data/heroes"
const MISSIONS_DIR := "res://data/missions"
const WARDS_DIR := "res://data/wards"
const PLAYTEST_PATH := "user://creator_studio_playtest.json"

const SCENE_DIRS := [
	"res://scenes/levels",
	"res://scenes/areas",
	"res://scenes/hub",
	"res://scenes/story",
	"res://scenes/bosses",
]

const PALETTE_ITEMS: Array[Dictionary] = [
	{"id": &"platform", "label": "Platform (SolidBlock)", "group": "Level"},
	{"id": &"story_beat", "label": "Story Beat (Banter)", "group": "Story"},
	{"id": &"talk_spot", "label": "Talk Spot (NPC Chat)", "group": "Story"},
	{"id": &"quest_giver", "label": "Quest Giver", "group": "Story"},
	{"id": &"lore_pickup", "label": "Lore Note Pickup", "group": "Pickups"},
	{"id": &"keepsake_pickup", "label": "Keepsake Pickup", "group": "Pickups"},
	{"id": &"item_pickup", "label": "Item Pickup", "group": "Pickups"},
	{"id": &"checkpoint", "label": "Checkpoint", "group": "Level"},
	{"id": &"ward_door", "label": "Ward Door", "group": "Level"},
	{"id": &"trooper", "label": "Enemy: Trooper", "group": "Enemies"},
	{"id": &"bruiser", "label": "Enemy: Bruiser", "group": "Enemies"},
	{"id": &"combat_drone", "label": "Enemy: Combat Drone", "group": "Enemies"},
]


# ------------------------------------------------------------------ resource listing

static func list_quests() -> Array[Dictionary]:
	return _list_resources(QUESTS_DIR, "QuestData")


static func list_lore() -> Array[Dictionary]:
	return _list_resources(LORE_DIR, "LoreData")


static func list_collectables() -> Array[Dictionary]:
	return _list_resources(COLLECTABLES_DIR, "CollectableData")


static func list_items() -> Array[Dictionary]:
	return _list_resources(ITEMS_DIR, "EquipmentData")


static func list_consumables() -> Array[Dictionary]:
	return _list_resources(CONSUMABLES_DIR, "ConsumableData")


static func list_heroes() -> Array[Dictionary]:
	return _list_resources(HEROES_DIR, "HeroData")


static func list_ward_ids() -> Array[StringName]:
	var seen := {}
	for dir_path: String in [MISSIONS_DIR, WARDS_DIR]:
		for file in _list_files(dir_path, ".tres"):
			var res := ResourceLoader.load(file)
			if res and "id" in res and StringName(res.get("id")) != &"":
				seen[StringName(res.get("id"))] = true
			else:
				seen[StringName(file.get_file().get_basename())] = true
	var out: Array[StringName] = []
	var keys := seen.keys()
	keys.sort()
	for k in keys:
		out.append(StringName(k))
	return out


static func list_hero_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for entry in list_heroes():
		var h := entry.resource as HeroData
		if h and h.id != &"":
			out.append(h.id)
	return out


static func list_item_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for entry in list_items():
		var it := entry.resource as EquipmentData
		if it and it.id != &"":
			out.append(it.id)
	out.sort()
	return out


static func list_playable_scenes() -> Array[String]:
	var out: Array[String] = []
	for dir_path: String in ["res://scenes/hub", "res://scenes/levels", "res://scenes/areas"]:
		out.append_array(_list_files(dir_path, ".tscn"))
	return out


static func list_test_scenes() -> Array[String]:
	return _list_files("res://tests", "_test.tscn")


# ------------------------------------------------------------------ validation & creation

static func validate_quest(q: QuestData) -> PackedStringArray:
	var warnings := PackedStringArray()
	if q == null:
		warnings.append("Quest resource is null.")
		return warnings
	if q.id == &"":
		warnings.append("Quest ID is empty.")
	if q.title.strip_edges() == "":
		warnings.append("Quest title is empty.")
	var wards := list_ward_ids()
	if q.ward == &"":
		warnings.append("No ward selected.")
	elif not wards.has(q.ward):
		warnings.append("Unknown ward ID: %s" % q.ward)
	if q.reward_item != &"" and not list_item_ids().has(q.reward_item):
		warnings.append("Unknown reward item ID: %s" % q.reward_item)
	if q.hero != &"" and not list_hero_ids().has(q.hero):
		warnings.append("Unknown hero ID: %s" % q.hero)
	if q.steps.is_empty():
		warnings.append("Quest has no steps yet.")
	return warnings


static func make_new_quest(id: StringName, title: String, ward: StringName) -> QuestData:
	var q := QuestData.new()
	q.id = id
	q.title = title
	q.ward = ward
	var step := QuestStep.new()
	step.text = "First step"
	step.needs = [StringName("%s_step_1" % id)]
	q.steps = [step]
	return q


static func make_new_lore(id: StringName, title: String, location: String) -> LoreData:
	var l := LoreData.new()
	l.id = id
	l.title = title
	l.location = location
	l.category = "Field Note"
	return l


static func make_new_collectable(id: StringName, title: String, ward: StringName) -> CollectableData:
	var c := CollectableData.new()
	c.id = id
	c.title = title
	c.ward = ward
	c.kind = CollectableData.Kind.KEEPSAKE
	return c


## Duplicates a .tres resource, updates its id and display_name/title, and saves it.
static func duplicate_resource(src_path: String, dst_path: String, new_id: StringName, new_name := "") -> Error:
	if not FileAccess.file_exists(src_path):
		return ERR_FILE_NOT_FOUND
	var src := ResourceLoader.load(src_path, "", ResourceLoader.CACHE_MODE_IGNORE)
	if src == null:
		return ERR_CANT_OPEN
	var copy := src.duplicate(true)
	if "id" in copy:
		copy.set("id", new_id)
	if new_name != "":
		if "display_name" in copy:
			copy.set("display_name", new_name)
		elif "title" in copy:
			copy.set("title", new_name)
	return ResourceSaver.save(copy, dst_path)


static func slugify(text: String) -> String:
	var s := text.strip_edges().to_lower()
	var out := ""
	for i in s.length():
		var ch := s[i]
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			out += ch
		elif ch in [" ", "-", "_"] and not out.ends_with("_"):
			out += "_"
	return out.strip_edges().trim_prefix("_").trim_suffix("_")


# ------------------------------------------------------------------ audio catalogue

## Returns [{name, path, exists, borrowed_from}] for all music tracks in assets/music and scenes.
static func list_music_tracks() -> Array[Dictionary]:
	var names := {}
	var d := DirAccess.open(Music.FOLDER)
	if d:
		d.list_dir_begin()
		var fn := d.get_next()
		while fn != "":
			if not d.current_is_dir():
				var ext := fn.get_extension().to_lower()
				if ext in Music.EXTENSIONS:
					names[fn.get_basename()] = Music.FOLDER.path_join(fn)
			fn = d.get_next()
		d.list_dir_end()
	for track_name: String in find_music_usages().keys():
		if not names.has(track_name):
			names[track_name] = ""
	var keys := names.keys()
	keys.sort()
	var out: Array[Dictionary] = []
	for k in keys:
		var path: String = names[k]
		var borrowed := String(Music.BORROWED.get(StringName(k), &""))
		out.append({
			"name": String(k),
			"path": path,
			"exists": path != "",
			"borrowed_from": borrowed,
		})
	return out


## Returns [{name, path, is_placeholder, volume, pitch}] for every Sfx.EVENTS key.
static func list_sfx_events() -> Array[Dictionary]:
	var keys := Sfx.EVENTS.keys()
	keys.sort()
	var out: Array[Dictionary] = []
	for k in keys:
		var ev := String(k)
		var info: Dictionary = Sfx.EVENTS[k]
		var path := ""
		var is_placeholder := false
		for ext: String in Sfx.EXTENSIONS:
			var real_p := Sfx.DIR + ev + "." + ext
			if FileAccess.file_exists(real_p):
				path = real_p
				break
		if path == "":
			for ext: String in Sfx.EXTENSIONS:
				var ph_p := Sfx.PLACEHOLDER_DIR + ev + "." + ext
				if FileAccess.file_exists(ph_p):
					path = ph_p
					is_placeholder = true
					break
		out.append({
			"name": ev,
			"path": path,
			"is_placeholder": is_placeholder,
			"volume": float(info.get("volume", 0.0)),
			"pitch": float(info.get("pitch", 0.0)),
		})
	return out


## Scans .tscn files for `music = &"track_name"` references: {track_name -> [file_labels]}.
static func find_music_usages() -> Dictionary:
	var usages := {}
	var re := RegEx.new()
	re.compile('music\\s*=\\s*&"([^"]+)"')
	for dir_path: String in SCENE_DIRS:
		for file in _list_files(dir_path, ".tscn"):
			var content := FileAccess.get_file_as_string(file)
			for m in re.search_all(content):
				var track := m.get_string(1)
				if not usages.has(track):
					usages[track] = []
				var label := file.get_file()
				if not (label in usages[track]):
					usages[track].append(label)
	return usages


# ------------------------------------------------------------------ play tester

static func write_playtest(config: Dictionary, path := PLAYTEST_PATH) -> Error:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(config, "\t"))
	f.close()
	return OK


# ------------------------------------------------------------------ new area wizard

## Creates a clean starter side-area .tscn with CameraBounds, a floor SolidBlock,
## and a return WardDoor wired to `parent_ward`.
static func create_side_area_scene(area_name: String, parent_ward: StringName, out_path: String) -> Error:
	var clean_name := area_name.strip_edges()
	if clean_name == "" or out_path.strip_edges() == "":
		return ERR_INVALID_PARAMETER

	var root := Node2D.new()
	root.name = clean_name.to_pascal_case()

	var bounds := StageBounds.new()
	bounds.name = "CameraBounds"
	bounds.position = Vector2(-120, -420)
	bounds.size = Vector2(1800, 620)
	root.add_child(bounds)
	bounds.owner = root

	var level := Node2D.new()
	level.name = "Level"
	root.add_child(level)
	level.owner = root

	var floor_block := SolidBlock.new()
	floor_block.name = "Floor"
	floor_block.position = Vector2(-120, 0)
	floor_block.size = Vector2(1800, 120)
	level.add_child(floor_block)
	floor_block.owner = root

	var doors := Node2D.new()
	doors.name = "Doors"
	root.add_child(doors)
	doors.owner = root

	var exit_door := WardDoor.new()
	exit_door.name = "ExitDoor"
	exit_door.position = Vector2(60, 0)
	exit_door.ward = parent_ward
	exit_door.sign = String(parent_ward).replace("_", " ").to_upper()
	doors.add_child(exit_door)
	exit_door.owner = root

	var story := Node2D.new()
	story.name = "Story"
	root.add_child(story)
	story.owner = root

	var packed := PackedScene.new()
	var pack_err := packed.pack(root)
	root.free()
	if pack_err != OK:
		return pack_err
	return ResourceSaver.save(packed, out_path)


# ------------------------------------------------------------------ stage palette

static func make_palette_node(item_id: StringName, at_pos: Vector2) -> Node2D:
	var node: Node2D = null
	match item_id:
		&"platform":
			var b := SolidBlock.new()
			b.name = "Platform"
			b.size = Vector2(160, 24)
			node = b
		&"story_beat":
			var sb := StoryBeat.new()
			sb.name = "StoryBeat"
			sb.lines = PackedStringArray(["RENJI: ..."])
			node = sb
		&"talk_spot":
			var ts := TalkSpot.new()
			ts.name = "TalkSpot"
			ts.lines = PackedStringArray(["RENJI: Hello."])
			node = ts
		&"quest_giver":
			var qg := QuestGiver.new()
			qg.name = "QuestGiver"
			qg.offer = PackedStringArray(["RENJI: Need a hand?"])
			node = qg
		&"lore_pickup":
			var lp := LorePickup.new()
			lp.name = "LorePickup"
			node = lp
		&"keepsake_pickup":
			var kp := KeepsakePickup.new()
			kp.name = "KeepsakePickup"
			node = kp
		&"item_pickup":
			node = _instantiate_scene("res://scenes/items/item_pickup.tscn")
		&"checkpoint":
			var cp := StageCheckpoint.new()
			cp.name = "Checkpoint"
			node = cp
		&"ward_door":
			var wd := WardDoor.new()
			wd.name = "WardDoor"
			node = wd
		&"trooper":
			node = _instantiate_scene("res://scenes/enemies/trooper.tscn")
		&"bruiser":
			node = _instantiate_scene("res://scenes/enemies/bruiser.tscn")
		&"combat_drone":
			node = _instantiate_scene("res://scenes/enemies/combat_drone.tscn")
	if node:
		node.position = at_pos
	return node


# ------------------------------------------------------------------ internal helpers

static func _instantiate_scene(path: String) -> Node2D:
	if not ResourceLoader.exists(path):
		return null
	var packed := load(path) as PackedScene
	return packed.instantiate() as Node2D if packed else null


static func _list_resources(dir_path: String, expected_class: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for file in _list_files(dir_path, ".tres"):
		var res := ResourceLoader.load(file, "", ResourceLoader.CACHE_MODE_IGNORE)
		if res and (res.get_script() == null or res.get_script().get_global_name() == expected_class or res.get_class() == expected_class):
			out.append({
				"path": file,
				"file": file.get_file(),
				"resource": res,
			})
	return out


static func _list_files(dir_path: String, suffix: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	d.list_dir_begin()
	var fn := d.get_next()
	while fn != "":
		if not d.current_is_dir() and fn.ends_with(suffix):
			out.append(dir_path.path_join(fn))
		fn = d.get_next()
	d.list_dir_end()
	out.sort()
	return out
