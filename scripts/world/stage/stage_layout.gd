class_name StageLayout
extends RefCounted
## Turns a stage scene into the layout dictionary that layout.json holds, so
## tools outside Godot (the Blender set builder) see exactly what was placed
## in the editor. The scene is the source of truth; layout.json is written
## from it every time the scene is saved (addons/stage_tools).
##
## What a stage scene needs (see scenes/levels/cinder_ward.tscn):
##   Level/            SolidBlock nodes: the ground, walls and platforms (StairBlock for stairs)
##   Stage/Bounds      StageBounds: how far the camera may scroll
##   Stage/ArtZones/   StageArtZone nodes
##   Stage/Zones/      StageZone nodes
##   Stage/Checkpoints/ StageCheckpoint nodes
##   Hero              where the hero starts
##   Stage/BossArena   (optional) StageBossArena
##   Stage/Platforms/  (optional) MovingPlatform nodes
##   Stage/Areas/      (optional) SideArea nodes, in a SideDistrict scene
##   Relay             (optional) the goal

const COMMENT := "Written by Godot from the stage scene every time it is saved: edit the scene, not this file. Units are game pixels at 640x360, y grows downward. tools/blender/build_<stage>.py builds the 3D set from it. 40 px = 1 Blender metre."


static func collect(root: Node, px_per_metre := 40.0) -> Dictionary:
	var out := {"comment": COMMENT, "px_per_metre": _num(px_per_metre)}
	var bounds := root.get_node_or_null(^"Stage/Bounds") as StageBounds
	if bounds:
		var r := bounds.rect()
		out["bounds"] = {"left": _num(r.position.x), "right": _num(r.end.x), "top": _num(r.position.y), "bottom": _num(r.end.y)}
	var hero := root.get_node_or_null(^"Hero") as Node2D
	if hero:
		out["spawn"] = _vec(hero.global_position)

	var art := []
	for z in _children(root, ^"Stage/ArtZones", "StageArtZone"):
		var x0: float = z.global_position.x
		art.append({"x0": _num(x0), "x1": _num(x0 + z.width), "style": z.style, "ground": _num(z.global_position.y)})
		if not z.wet_road:
			art[-1]["wet_road"] = false
	art.sort_custom(func(a, b): return a["x0"] < b["x0"])
	out["art_zones"] = art

	var solids := []
	for b in _children(root, ^"Level", "SolidBlock"):
		var s := {"id": String(b.name).to_snake_case(), "kind": b.kind,
			"x": _num(b.global_position.x), "y": _num(b.global_position.y),
			"w": _num(b.size.x), "h": _num(b.size.y)}
		if b.one_way:
			s["one_way"] = true
		if b.live:
			s["live"] = true
		solids.append(s)
	for b in _children(root, ^"Level", "StairBlock"):
		var s := {"id": String(b.name).to_snake_case(), "kind": b.kind, "stair": "down" if b.down_right else "up",
			"x": _num(b.global_position.x), "y": _num(b.global_position.y),
			"w": _num(b.size.x), "h": _num(b.size.y)}
		if b.walk_past:
			s["walk_past"] = true
		solids.append(s)
	out["solids"] = solids

	var cps := []
	for c in _children(root, ^"Stage/Checkpoints", "StageCheckpoint"):
		cps.append({"x": _num(c.trigger_x()), "spawn": _vec(c.global_position)})
	cps.sort_custom(func(a, b): return a["x"] < b["x"])
	out["checkpoints"] = cps

	var zones := []
	for z in _children(root, ^"Stage/Zones", "StageZone"):
		zones.append({"x": _num(z.global_position.x), "name": z.title, "sub": z.subtitle,
			"rain": z.rain, "ambient": z.ambient.to_html(false), "music": String(z.music)})
	zones.sort_custom(func(a, b): return a["x"] < b["x"])
	out["zones"] = zones

	var arena := root.get_node_or_null(^"Stage/BossArena") as StageBossArena
	if arena:
		var left := arena.global_position.x
		out["boss_arena"] = {"left": _num(left), "right": _num(left + arena.width),
			"trigger_x": _num(left + arena.trigger_offset), "floor": _num(arena.global_position.y),
			"music": String(arena.music)}

	var relay := root.get_node_or_null(^"Relay") as Node2D
	if relay:
		out["relay"] = {"x": _num(relay.global_position.x), "y": _num(relay.global_position.y)}

	var gates := []
	for g in _children(root, ^"Stage/Gates", "FlameGate"):
		gates.append({"id": String(g.name).to_snake_case(),
			"x": _num(g.global_position.x), "y": _num(g.global_position.y),
			"w": _num(g.size.x), "h": _num(g.size.y)})
	if not gates.is_empty():
		out["gates"] = gates

	var hazards := []
	for h in _children(root, ^"Stage/Hazards", "ArcHazard"):
		hazards.append({"id": String(h.name).to_snake_case(),
			"x": _num(h.global_position.x), "y": _num(h.global_position.y),
			"w": _num(h.width), "h": _num(h.height)})
	if not hazards.is_empty():
		out["hazards"] = hazards

	var lasers := []
	for l in _children(root, ^"Stage/Hazards", "LaserGrid"):
		lasers.append({"id": String(l.name).to_snake_case(),
			"x": _num(l.global_position.x), "y": _num(l.global_position.y),
			"w": _num(l.width), "h": _num(l.height), "sealed": l.sealed})
	if not lasers.is_empty():
		out["lasers"] = lasers

	var platforms := []
	for m in _children(root, ^"Stage/Platforms", "MovingPlatform"):
		platforms.append({"id": String(m.name).to_snake_case(), "style": m.style,
			"x": _num(m.global_position.x), "y": _num(m.global_position.y), "w": _num(m.size.x),
			"dx": _num(m.travel.x), "dy": _num(m.travel.y)})
	if not platforms.is_empty():
		out["platforms"] = platforms

	var lights := []
	for l in _children(root, ^"Stage/SearchLights", "SearchLight"):
		lights.append({"x": _num(l.global_position.x), "y": _num(l.global_position.y)})
	if not lights.is_empty():
		out["search_lights"] = lights

	var pits := []
	for p in _children(root, ^"Stage/Pits", "PitZone"):
		pits.append({"id": String(p.name).to_snake_case(),
			"x": _num(p.global_position.x), "y": _num(p.global_position.y),
			"w": _num(p.size.x), "h": _num(p.size.y)})
	if not pits.is_empty():
		out["pits"] = pits

	var ambushes := []
	for a in _children(root, ^"Stage/Ambushes", "AmbushArena"):
		var left: float = a.global_position.x
		ambushes.append({"id": String(a.name).to_snake_case(),
			"left": _num(left), "right": _num(left + a.width),
			"trigger_x": _num(left + a.trigger_offset), "floor": _num(a.global_position.y)})
	if not ambushes.is_empty():
		out["ambushes"] = ambushes

	var doors := []
	for d in _children(root, ^"Stage/Doors", "BuildingDoor"):
		doors.append({"id": String(d.name).to_snake_case(),
			"x": _num(d.global_position.x), "y": _num(d.global_position.y),
			"style": d.style, "label": d.label, "inside": d.inside_building})
	if not doors.is_empty():
		out["doors"] = doors

	var exits := []
	for e in _children(root, ^"Stage/Exits", "WardDoor"):
		exits.append({"id": String(e.name).to_snake_case(),
			"x": _num(e.global_position.x), "y": _num(e.global_position.y), "ward": String(e.ward)})
	if not exits.is_empty():
		out["exits"] = exits

	var areas := []
	for a in _children(root, ^"Stage/Areas", "SideArea"):
		areas.append({"id": String(a.name).to_snake_case(),
			"x": _num(a.global_position.x), "y": _num(a.global_position.y),
			"w": _num(a.size.x), "h": _num(a.size.y)})
	if not areas.is_empty():
		out["side_areas"] = areas

	var lore := []
	for l in _children(root, ^"Stage/Lore", "LorePickup"):
		lore.append({"id": String(l.name).to_snake_case(),
			"lore_id": String(l.lore_id),
			"x": _num(l.global_position.x), "y": _num(l.global_position.y)})
	if not lore.is_empty():
		out["lore"] = lore
	return out


## Writes the layout as JSON, one solid / zone / checkpoint per line so diffs
## stay readable. Returns OK or the file error.
static func write(layout: Dictionary, path: String) -> Error:
	var lines := PackedStringArray()
	var keys := layout.keys()
	for i in keys.size():
		var k: String = keys[i]
		var v = layout[k]
		var text := ""
		if v is Array and not v.is_empty() and v[0] is Dictionary:
			var rows := PackedStringArray()
			for row in v:
				rows.append("    " + JSON.stringify(row, "", false))
			text = "[\n" + ",\n".join(rows) + "\n  ]"
		else:
			text = JSON.stringify(v, "", false)
		lines.append("  %s: %s" % [JSON.stringify(k), text])
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string("{\n" + ",\n".join(lines) + "\n}\n")
	return OK


static func _children(root: Node, path: NodePath, type: String) -> Array:
	var parent := root.get_node_or_null(path)
	var out := []
	if parent == null:
		return out
	for c in parent.get_children():
		var script := c.get_script() as Script
		if script and script.get_global_name() == type:
			out.append(c)
	return out


## Whole numbers are written without ".0" so the file stays tidy.
static func _num(v: float):
	return int(v) if is_equal_approx(v, roundf(v)) else snappedf(v, 0.01)


static func _vec(v: Vector2) -> Array:
	return [_num(v.x), _num(v.y)]
