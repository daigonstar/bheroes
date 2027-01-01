@tool
class_name BossSheetBuilder
extends RefCounted
## Reads and writes SpriteSheet-compatible anims.json files so users can attach
## existing enemy sheets or configure raw PNG sprite sheets inside the Boss Editor.


## Writes an anims.json file describing a row-based sprite sheet.
## `spec` keys:
##   id (String), sheet (String filename or path relative to json_path),
##   cell_w (int), cell_h (int), anchor_x (int), anchor_y (int),
##   density (int, default 1), scale (float, default 1.0),
##   animations (Array[Dictionary] with name, row, frames, fps, loop, optional speed).
static func write_anims_json(json_path: String, spec: Dictionary) -> Dictionary:
	var cell_w := int(spec.get("cell_w", 0))
	var cell_h := int(spec.get("cell_h", 0))
	var sheet_file := String(spec.get("sheet", "")).strip_edges()
	var anims_in: Array = spec.get("animations", [])

	if json_path.strip_edges() == "":
		return {"ok": false, "error": "Output anims.json path is empty."}
	if cell_w <= 0 or cell_h <= 0:
		return {"ok": false, "error": "Cell width and height must be greater than 0."}
	if sheet_file == "":
		return {"ok": false, "error": "Sprite sheet PNG filename is empty."}
	if anims_in.is_empty():
		return {"ok": false, "error": "At least one animation row is required."}

	var base_dir := json_path.get_base_dir()
	var png_path := base_dir.path_join(sheet_file)
	if not FileAccess.file_exists(png_path):
		return {"ok": false, "error": "Sprite sheet image not found at %s." % png_path}

	var animations := {}
	for entry in anims_in:
		if not (entry is Dictionary):
			continue
		var anim_name := String(entry.get("name", "")).strip_edges()
		if anim_name == "":
			continue
		var row := maxi(int(entry.get("row", 0)), 0)
		var frame_count := maxi(int(entry.get("frames", 1)), 1)
		var fps := maxf(float(entry.get("fps", 8.0)), 0.5)
		var loop := bool(entry.get("loop", false))
		var row_dict := {
			"row": row,
			"frames": frame_count,
			"fps": fps,
			"loop": loop,
		}
		if entry.has("speed") and float(entry["speed"]) > 0.0:
			row_dict["speed"] = float(entry["speed"])
		animations[anim_name] = row_dict

	if animations.is_empty():
		return {"ok": false, "error": "No valid named animations provided."}

	var payload := {
		"id": String(spec.get("id", json_path.get_base_dir().get_file())),
		"sheet": sheet_file,
		"density": maxi(int(spec.get("density", 1)), 1),
		"scale": maxf(float(spec.get("scale", 1.0)), 0.1),
		"cell_w": cell_w,
		"cell_h": cell_h,
		"anchor_x": int(spec.get("anchor_x", cell_w / 2)),
		"anchor_y": int(spec.get("anchor_y", cell_h - 4)),
		"animations": animations,
	}

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base_dir))
	var f := FileAccess.open(json_path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "error": "Could not open %s for writing." % json_path}
	f.store_string(JSON.stringify(payload, "  ") + "\n")
	f.close()

	# Invalidate SpriteSheet cache so live previews and tests pick up changes immediately.
	if SpriteSheet._cache.has(json_path):
		SpriteSheet._cache.erase(json_path)

	return {"ok": true, "path": json_path}


## Reads an existing anims.json into a dictionary suitable for the editor UI.
static func read_anims_json(json_path: String) -> Dictionary:
	if json_path.strip_edges() == "" or not FileAccess.file_exists(json_path):
		return {}
	var text := FileAccess.get_file_as_string(json_path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var meta: Dictionary = parsed
	var anim_list: Array[Dictionary] = []
	var anims: Dictionary = meta.get("animations", {})
	for anim_name: String in anims:
		var a: Dictionary = anims[anim_name]
		anim_list.append({
			"name": anim_name,
			"row": int(a.get("row", 0)),
			"frames": int(a.get("frames", 1)),
			"fps": float(a.get("fps", 8.0)),
			"loop": bool(a.get("loop", false)),
			"speed": float(a.get("speed", 0.0)),
		})
	anim_list.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["row"]) < int(y["row"]))
	return {
		"id": String(meta.get("id", "")),
		"sheet": String(meta.get("sheet", "sheet.png")),
		"density": int(meta.get("density", 1)),
		"scale": float(meta.get("scale", 1.0)),
		"cell_w": int(meta.get("cell_w", 64)),
		"cell_h": int(meta.get("cell_h", 64)),
		"anchor_x": int(meta.get("anchor_x", 32)),
		"anchor_y": int(meta.get("anchor_y", 60)),
		"animations": anim_list,
	}


## Returns sorted animation names available in an anims.json file.
static func list_animations(json_path: String) -> PackedStringArray:
	var out := PackedStringArray()
	var parsed := read_anims_json(json_path)
	if parsed.is_empty():
		return out
	for row: Dictionary in parsed.get("animations", []):
		out.append(String(row.get("name", "")))
	return out
