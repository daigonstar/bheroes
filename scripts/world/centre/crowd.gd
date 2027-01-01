@tool
class_name Crowd
extends Node2D
## A crowd of passers-by. Put it on the floor, set how wide a stretch they walk
## along and how many there are. They stand inside the 3D set at different
## depths behind the hero, so nobody is ever in the way of the game.
##
## The looks come from every folder in assets/npcs/ named centre_crowd_01, _02
## and so on: add another folder and it joins in. Each needs the rows idle,
## walk, look (up at the screens) and phone. A row can be a single picture:
## people standing still breathe a little, so nobody looks frozen.

enum Mood { BUSY, WATCHING, WARY }

const GROUP := &"crowd"
const LOOKS := "res://assets/npcs/centre_crowd_%02d/anims.json"
const PPM := 40.0
const CAMERA_DISTANCE := 12.0
## Nobody further than this from the middle of the screen is moved.
const AWAKE := 620.0
## How much taller someone gets as they breathe in, and how fast they breathe.
const BREATH := 0.012
const BREATH_SPEED := 1.9
## Vertical space a passer-by occupies above the floor, plus horizontal margin
## kept clear of low platforms, lockers, bins and steps.
const PERSON_HEIGHT := 84.0
const OBSTACLE_MARGIN := 16.0
const MIN_SPAN := 24.0

@export var width := 800.0:
	set(v):
		width = v
		queue_redraw()
@export_range(1, 40) var count := 12
## Metres behind the hero: the closest and the furthest of them.
@export var near := 0.9
@export var far := 5.0
## How many of them walk about. The rest stand, look up, or check their phones.
@export_range(0.0, 1.0) var walkers := 0.6
@export var tint := Color(0.86, 0.84, 0.95)
## Change it to shuffle who is where.
@export var shuffle := 1

## BUSY: going about the evening. WATCHING: everyone stops and looks up.
## WARY: they stand and turn to face the hero.
var mood := Mood.BUSY:
	set(v):
		mood = v
		for p in _people:
			p["left"] = 0.0

var _people: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
static var _sheets: Dictionary = {}


func _ready() -> void:
	add_to_group(GROUP)
	if Engine.is_editor_hint():
		return
	_build.call_deferred()


func _build() -> void:
	var set_3d := _set_node()
	if set_3d == null:
		return
	_rng.seed = shuffle * 7919 + int(global_position.x)
	var looks := _looks()
	if looks.is_empty():
		return
	var spans := walk_spans()
	var total_w := 0.0
	for span in spans:
		total_w += maxf(span.y - span.x, 1.0)
	for i in count:
		var sheet: SpriteSheet = looks[(i * 5 + shuffle) % looks.size()]
		var depth := lerpf(near, far, (i + _rng.randf()) / count)
		var spr := AnimatedSprite3D.new()
		spr.centered = false
		spr.shaded = false
		spr.texture_filter = sheet.filter_3d()
		spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		spr.pixel_size = (CAMERA_DISTANCE + depth) / CAMERA_DISTANCE / PPM
		var dim := lerpf(1.0, 0.72, inverse_lerp(0.0, 8.0, depth))
		spr.modulate = Color(tint.r * dim, tint.g * dim, tint.b * dim)
		spr.sprite_frames = sheet.frames
		set_3d.add_child(spr)
		var span := _pick_span(spans, total_w)
		var who := {
			"sprite": spr, "anchor": sheet.anchor, "cell": Vector2(sheet.cell_size), "depth": depth,
			"x": _rng.randf_range(span.x, span.y), "min_x": span.x, "max_x": span.y,
			"dir": 1 if _rng.randf() < 0.5 else -1,
			"speed": _rng.randf_range(26.0, 48.0), "walks": _rng.randf() < walkers, "left": 0.0,
			"breath": _rng.randf() * TAU,
		}
		_people.append(who)
		_next(who)
		_place(who)


## Clear local X ranges inside [0, width] that avoid SolidBlocks overlapping a
## passer-by's height, so nobody spawns inside or walks through platforms.
func walk_spans() -> Array[Vector2]:
	var blocked: Array[Vector2] = []
	var level := _level_node()
	if level:
		var floor_y := global_position.y
		var head_y := floor_y - PERSON_HEIGHT
		for child in level.get_children():
			var block := child as SolidBlock
			if block == null:
				continue
			var top := block.global_position.y
			var bottom := top + block.size.y
			if top >= floor_y or bottom <= head_y:
				continue
			var left := block.global_position.x - global_position.x - OBSTACLE_MARGIN
			var right := block.global_position.x + block.size.x - global_position.x + OBSTACLE_MARGIN
			if right <= 0.0 or left >= width:
				continue
			blocked.append(Vector2(maxf(left, 0.0), minf(right, width)))
	if blocked.is_empty():
		return [Vector2(0.0, width)]
	blocked.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var spans: Array[Vector2] = []
	var cursor := 0.0
	for b in blocked:
		if b.x - cursor >= MIN_SPAN:
			spans.append(Vector2(cursor, b.x))
		cursor = maxf(cursor, b.y)
	if width - cursor >= MIN_SPAN:
		spans.append(Vector2(cursor, width))
	return spans if not spans.is_empty() else ([Vector2(0.0, width)] as Array[Vector2])


func _pick_span(spans: Array[Vector2], total_w: float) -> Vector2:
	var roll := _rng.randf() * total_w
	for span in spans:
		roll -= maxf(span.y - span.x, 1.0)
		if roll <= 0.0:
			return span
	return spans[-1]


func _level_node() -> Node2D:
	var node := get_parent()
	while node:
		if node is SideDistrict or node is CinderWardLevel:
			return node.get_node_or_null(^"Level") as Node2D
		node = node.get_parent()
	return null


## The 3D set this crowd belongs in: its district's, or the stage's own.
func _set_node() -> Node3D:
	var node := get_parent()
	while node:
		if node is SideDistrict:
			return node.get_node(^"Set3D") as Node3D
		if node is CinderWardLevel:
			return node.get_node(^"Set3D/Ward") as Node3D
		node = node.get_parent()
	return null


static func _looks() -> Array[SpriteSheet]:
	var out: Array[SpriteSheet] = []
	for i in range(1, 100):
		var path := LOOKS % i
		if not FileAccess.file_exists(path):
			break
		if not _sheets.has(path):
			_sheets[path] = SpriteSheet.load_sheet(path)
		out.append(_sheets[path])
	return out


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _people.is_empty():
		return
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var seen := cam.get_screen_center_position()
	if absf(seen.y - global_position.y) > 900.0 or seen.x < global_position.x - AWAKE or seen.x > global_position.x + width + AWAKE:
		return
	var hero := get_tree().get_first_node_in_group(&"hero") as Node2D
	for who in _people:
		who["left"] -= delta
		if who["left"] <= 0.0:
			_next(who)
		var spr: AnimatedSprite3D = who["sprite"]
		if spr.animation == &"walk":
			SpriteSheet.keep_step(spr, who["speed"])
			who["x"] += who["dir"] * who["speed"] * delta
			if who["x"] < who["min_x"] or who["x"] > who["max_x"]:
				who["dir"] = -who["dir"]
				who["x"] = clampf(who["x"], who["min_x"], who["max_x"])
		elif mood == Mood.WARY and hero:
			who["dir"] = 1 if hero.global_position.x > global_position.x + who["x"] else -1
		who["breath"] += delta * BREATH_SPEED
		spr.scale.y = 1.0 if spr.animation == &"walk" else 1.0 + BREATH * sin(who["breath"])
		_place(who)


## What this person does next, and for how long.
func _next(who: Dictionary) -> void:
	var anim := &"walk"
	who["left"] = _rng.randf_range(4.0, 11.0)
	match mood:
		Mood.WATCHING:
			anim = &"look"
		Mood.WARY:
			anim = &"idle"
		_:
			if not who["walks"] or _rng.randf() < 0.25:
				anim = [&"idle", &"phone", &"look"][_rng.randi() % 3]
				who["left"] *= 0.7
			if _rng.randf() < 0.2:
				who["dir"] = -who["dir"]
	var spr: AnimatedSprite3D = who["sprite"]
	if spr.animation != anim or not spr.is_playing():
		spr.speed_scale = 1.0
		spr.play(anim)
		spr.frame = _rng.randi() % spr.sprite_frames.get_frame_count(anim)


func _place(who: Dictionary) -> void:
	var spr: AnimatedSprite3D = who["sprite"]
	var anchor: Vector2 = who["anchor"]
	var cell: Vector2 = who["cell"]
	spr.flip_h = who["dir"] < 0
	spr.offset = Vector2(-(cell.x - anchor.x if spr.flip_h else anchor.x), anchor.y - cell.y)
	spr.global_position = Vector3((global_position.x + who["x"]) / PPM, -global_position.y / PPM, -who["depth"])


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var c := Color(0.6, 0.9, 1.0)
	draw_rect(Rect2(0, -76, width, 76), Color(c, 0.5), false, 1.0)
	StageDraw.label(self, Vector2(4, -80), "%s: %d people" % [name, count], c)
