@tool
class_name BossCatalogue
extends RefCounted
## Discovers levels, saved BossData resources, enemy sprite sheets, music tracks,
## equipment drops, and enemy summon scenes, and safely places/updates/removes
## CustomBossFight nodes in level .tscn files.

const BOSSES_DIR := "res://data/bosses"
const LEVEL_DIRS := [
	"res://scenes/levels",
	"res://scenes/areas",
]
const ENEMY_SHEETS_DIR := "res://assets/enemies"
const ENEMY_SCENES_DIR := "res://scenes/enemies"
const MUSIC_DIR := "res://assets/music"
const EQUIPMENT_DIR := "res://data/equipment"


## Lists all custom boss .tres files under res://data/bosses/.
static func list_boss_files(dir_path: String = BOSSES_DIR) -> PackedStringArray:
	return _list_files(dir_path, ".tres")


## Lists all level and area .tscn scenes in the project.
static func list_levels(dirs: Array = LEVEL_DIRS) -> PackedStringArray:
	var out := PackedStringArray()
	for d: String in dirs:
		for f in _list_files(d, ".tscn"):
			out.append(f)
	return out


## Lists all anims.json files under res://assets/enemies/.
static func list_sprite_sheets(base_dir: String = ENEMY_SHEETS_DIR) -> PackedStringArray:
	var out := PackedStringArray()
	var dir := DirAccess.open(base_dir)
	if dir == null:
		return out
	var subdirs := dir.get_directories()
	subdirs.sort()
	for sub: String in subdirs:
		var candidate := base_dir.path_join(sub).path_join("anims.json")
		if FileAccess.file_exists(candidate):
			out.append(candidate)
	return out


## Lists available music track names (file basenames in res://assets/music/).
static func list_music_tracks(base_dir: String = MUSIC_DIR) -> PackedStringArray:
	var out := PackedStringArray()
	var seen := {}
	var dir := DirAccess.open(base_dir)
	if dir == null:
		return out
	var files := dir.get_files()
	files.sort()
	for f: String in files:
		if f.ends_with(".ogg") or f.ends_with(".wav") or f.ends_with(".mp3"):
			var stem := f.get_basename()
			if not seen.has(stem):
				seen[stem] = true
				out.append(stem)
	return out


## Lists equipment IDs from res://data/equipment/*.tres.
static func list_equipment_ids(base_dir: String = EQUIPMENT_DIR) -> PackedStringArray:
	var out := PackedStringArray()
	for path in _list_files(base_dir, ".tres"):
		out.append(path.get_file().get_basename())
	return out


## Lists enemy .tscn scenes usable for SUMMON specials.
static func list_enemy_scenes(base_dir: String = ENEMY_SCENES_DIR) -> PackedStringArray:
	return _list_files(base_dir, ".tscn")


## Saves a BossData resource to res://data/bosses/<id>.tres (or explicit path).
static func save_boss_data(data: BossData, path: String = "") -> Dictionary:
	if data == null:
		return {"ok": false, "error": "BossData is null."}
	var target := path
	if target.strip_edges() == "":
		var safe_id := String(data.id).strip_edges().to_lower().replace(" ", "_")
		if safe_id == "":
			return {"ok": false, "error": "Boss id is empty."}
		target = BOSSES_DIR.path_join(safe_id + ".tres")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target.get_base_dir()))
	var err := ResourceSaver.save(data, target)
	if err != OK:
		return {"ok": false, "error": "ResourceSaver failed with code %d." % err}
	return {"ok": true, "path": target}


## Returns descriptors for CustomBossFight nodes placed directly under a level scene root.
static func list_bosses_in_level(level_path: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not FileAccess.file_exists(level_path):
		return out
	var packed := ResourceLoader.load(level_path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if packed == null:
		return out
	var root := packed.instantiate()
	if root == null:
		return out
	for child in root.get_children():
		if child is CustomBossFight:
			var f := child as CustomBossFight
			out.append({
				"node_name": String(f.name),
				"boss_data_path": f.boss_data.resource_path if f.boss_data else "",
				"boss_title": f.boss_title,
				"arena_left": f.arena_left,
				"arena_right": f.arena_right,
				"trigger_x": f.trigger_x,
				"floor_y": f.floor_y,
			})
	root.free()
	return out


## Places or updates a CustomBossFight node in `level_path` referencing `boss_data_path`.
## Also updates Stage/BossArena if a Stage node exists in the level.
static func place_boss_in_level(level_path: String, boss_data_path: String, arena_opts: Dictionary = {}) -> Dictionary:
	if not FileAccess.file_exists(level_path):
		return {"ok": false, "error": "Level scene not found: %s" % level_path}
	if not FileAccess.file_exists(boss_data_path):
		return {"ok": false, "error": "BossData resource not found: %s" % boss_data_path}

	var boss_data := ResourceLoader.load(boss_data_path, "", ResourceLoader.CACHE_MODE_IGNORE) as BossData
	if boss_data == null:
		return {"ok": false, "error": "Could not load BossData from %s" % boss_data_path}

	var packed := ResourceLoader.load(level_path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if packed == null:
		return {"ok": false, "error": "Could not load level scene %s" % level_path}

	var root := packed.instantiate()
	if root == null:
		return {"ok": false, "error": "Could not instantiate level scene %s" % level_path}

	var node_name := String(arena_opts.get("node_name", "")).strip_edges()
	if node_name == "":
		node_name = "CustomBoss_" + String(boss_data.id).capitalize().replace(" ", "")

	var fight: CustomBossFight = null
	for child in root.get_children():
		if child is CustomBossFight and (child.name == node_name or (child.boss_data and child.boss_data.resource_path == boss_data_path)):
			fight = child as CustomBossFight
			break

	if fight == null:
		fight = CustomBossFight.new()
		fight.name = node_name
		root.add_child(fight)
		fight.owner = root

	var arena_left := float(arena_opts.get("arena_left", fight.arena_left))
	var arena_width := maxf(float(arena_opts.get("arena_width", maxf(fight.arena_right - arena_left, 900.0))), 160.0)
	var trigger_offset := clampf(float(arena_opts.get("trigger_offset", 160.0)), 16.0, arena_width - 16.0)
	var floor_y := float(arena_opts.get("floor_y", fight.floor_y))

	fight.boss_data = boss_data
	fight.arena_left = arena_left
	fight.arena_right = arena_left + arena_width
	fight.trigger_x = arena_left + trigger_offset
	fight.floor_y = floor_y

	# Sync Stage/BossArena if the level has a Stage container so StageLayout matches.
	var stage_node := root.get_node_or_null(^"Stage")
	if stage_node != null:
		var arena_node := stage_node.get_node_or_null(^"BossArena") as StageBossArena
		if arena_node == null:
			arena_node = StageBossArena.new()
			arena_node.name = "BossArena"
			stage_node.add_child(arena_node)
			arena_node.owner = root
		arena_node.position = Vector2(arena_left, floor_y)
		arena_node.width = arena_width
		arena_node.trigger_offset = trigger_offset
		if boss_data.music_track != &"":
			arena_node.music = boss_data.music_track

	var out_packed := PackedScene.new()
	var pack_err := out_packed.pack(root)
	root.free()
	if pack_err != OK:
		return {"ok": false, "error": "Failed to pack level scene (code %d)." % pack_err}

	var save_err := ResourceSaver.save(out_packed, level_path)
	if save_err != OK:
		return {"ok": false, "error": "Failed to save level scene (code %d)." % save_err}

	return {"ok": true, "node_name": node_name, "level_path": level_path}


## Removes a named CustomBossFight node from `level_path` and saves the scene.
static func remove_boss_from_level(level_path: String, node_name: String) -> Dictionary:
	if not FileAccess.file_exists(level_path):
		return {"ok": false, "error": "Level scene not found: %s" % level_path}
	var packed := ResourceLoader.load(level_path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if packed == null:
		return {"ok": false, "error": "Could not load level scene %s" % level_path}
	var root := packed.instantiate()
	if root == null:
		return {"ok": false, "error": "Could not instantiate level scene %s" % level_path}

	var target := root.get_node_or_null(NodePath(node_name))
	if target == null or not (target is CustomBossFight):
		root.free()
		return {"ok": false, "error": "CustomBossFight '%s' not found in %s." % [node_name, level_path]}

	root.remove_child(target)
	target.free()

	var out_packed := PackedScene.new()
	var pack_err := out_packed.pack(root)
	root.free()
	if pack_err != OK:
		return {"ok": false, "error": "Failed to pack level scene (code %d)." % pack_err}
	var save_err := ResourceSaver.save(out_packed, level_path)
	if save_err != OK:
		return {"ok": false, "error": "Failed to save level scene (code %d)." % save_err}
	return {"ok": true}


static func _list_files(dir_path: String, ext: String) -> PackedStringArray:
	var out := PackedStringArray()
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	var files := dir.get_files()
	files.sort()
	for f: String in files:
		if f.ends_with(ext):
			out.append(dir_path.path_join(f))
	return out
