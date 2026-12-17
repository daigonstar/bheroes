class_name WardDressing
extends Node2D
## Builds a ward's 2D art from a dressing file: tiles on every solid shape,
## walls, props, lights and the parallax skyline. Collision is not touched
## here, it still comes from the level's layout.json.
##
## Dressing file (see levels/cinder_ward/dressing.json):
##   pieces  name: [sheet, col, row, x0, y0, x1, y1]  a rect measured from the
##           top left of that cell. It may run on into neighbouring cells.
##   kinds   layout kind: how to skin those solids
##   fill    [layer, [pieces], x, y, w, h, {options}]   tiles an area
##   put     [layer, piece, x, y, {options}]            x = left, y = BOTTOM
##   lights  [x, y, "rrggbb", radius, energy, {options}]
## Options: tint "rrggbb", flip, glow (ignores the dark), seed.
## Light options: halo (size of the visible glow), flicker, wet (street y to
## draw a reflection at).

const TILE_DIR := "res://assets/tilesets/cinder_ward/"
const LAYERS := {
	"wall": -40, "detail": -35, "back": -30, "prop": -20, "ground": -15,
	"ledge": -10, "near": -5, "front": 20,
}

@export_file("*.json") var dressing_path := "res://levels/cinder_ward/dressing.json"

var lights: Array[PointLight2D] = []

var _data: Dictionary
var _cells: Dictionary
var _sheets := {}
var _layers := {}
var _unshaded := CanvasItemMaterial.new()
var _add := CanvasItemMaterial.new()
var _light_tex: GradientTexture2D
var _flicker: Array = []
var _t := 0.0


func build(layout: Dictionary) -> void:
	_data = JSON.parse_string(FileAccess.get_file_as_string(dressing_path))
	_cells = JSON.parse_string(FileAccess.get_file_as_string(TILE_DIR + "atlas.json"))
	for sheet in _cells:
		_sheets[sheet] = load(TILE_DIR + sheet + ".png")
	_unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_light_tex = _make_light_texture()
	for id in LAYERS:
		var n := Node2D.new()
		n.name = String(id).to_pascal_case()
		n.z_index = LAYERS[id]
		add_child(n)
		_layers[id] = n
	for s in layout.get("solids", []):
		_skin_solid(s)
	for f in _data.get("fill", []):
		_fill(f[0], f[1], Rect2(f[2], f[3], f[4], f[5]), f[6] if f.size() > 6 else {})
	for p in _data.get("put", []):
		_put(p[0], p[1], p[2], p[3], p[4] if p.size() > 4 else {})
	for l in _data.get("lights", []):
		_light(l)


func _process(delta: float) -> void:
	_t += delta
	for f in _flicker:
		var n := sin(_t * 9.0 + f[2]) * sin(_t * 23.0 + f[2] * 2.0)
		var k := 0.45 if n > 0.72 else 1.0
		f[0].energy = f[1] * k
		if f[3]:
			f[3].modulate.a = f[4] * k


func rect_of(piece: String) -> Rect2:
	var p: Array = _data["pieces"][piece]
	var cell: Array = _cells[p[0]]["cell"]
	var o := Vector2(p[1] * cell[0], p[2] * cell[1])
	return Rect2(o + Vector2(p[3], p[4]), Vector2(p[5] - p[3], p[6] - p[4]))


func _sprite(layer: String, piece: String, region: Rect2, at: Vector2, opt: Dictionary) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _sheets[_data["pieces"][piece][0]]
	s.centered = false
	s.region_enabled = true
	s.region_rect = region
	s.position = at
	s.flip_h = opt.get("flip", false)
	if opt.has("tint"):
		s.modulate = Color.html(opt["tint"])
	if opt.get("glow", false):
		s.material = _unshaded
	_layers[layer].add_child(s)
	return s


func _put(layer: String, piece: String, x: float, y: float, opt: Dictionary) -> void:
	var r := rect_of(piece)
	_sprite(layer, piece, r, Vector2(x, y - r.size.y), opt)


## Tiles an area with the given pieces in a steady shuffled order, cropping
## the last row and column to fit.
func _fill(layer: String, pieces: Array, area: Rect2, opt: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(opt.get("seed", area.position.x * 7 + area.position.y))
	var y := 0.0
	while y < area.size.y:
		var row_h := rect_of(pieces[0]).size.y
		var x := 0.0
		while x < area.size.x:
			var piece: String = pieces[rng.randi() % pieces.size()]
			var r := rect_of(piece)
			r.size = r.size.min(area.size - Vector2(x, y))
			_sprite(layer, piece, r, area.position + Vector2(x, y), opt)
			x += r.size.x
		y += row_h


## One strip of exactly w pixels that keeps the piece's own left and right
## ends, so ledges of any width look finished.
func _span(layer: String, piece: String, at: Vector2, w: float, h: float, opt: Dictionary) -> void:
	var full := rect_of(piece)
	full.size.y = minf(full.size.y, h)
	var x := 0.0
	while w - x > full.size.x:
		# Leave at least half the strip for the closing piece.
		var step := full.size.x if w - x >= full.size.x * 1.5 else floorf((w - x) / 2.0)
		_sprite(layer, piece, Rect2(full.position, Vector2(step, full.size.y)), at + Vector2(x, 0), opt)
		x += step
	var rest := w - x
	if x == 0.0 and rest < full.size.x:
		var half := floorf(rest / 2.0)
		_sprite(layer, piece, Rect2(full.position, Vector2(half, full.size.y)), at, opt)
		x = half
		rest = w - half
	_sprite(layer, piece, Rect2(full.position + Vector2(full.size.x - rest, 0), Vector2(rest, full.size.y)),
		at + Vector2(x, 0), opt)


func _skin_solid(s: Dictionary) -> void:
	var skin: Dictionary = _data["kinds"].get(s["kind"], {})
	skin = _data["kinds"].get(s["id"], skin)
	var at := Vector2(s["x"], s["y"])
	var size := Vector2(s["w"], s["h"])
	var body: Array = skin.get("body", [])
	if body.size() > 0:
		var inset: float = skin.get("body_inset", 0)
		_fill("ground", body, Rect2(at + Vector2(0, inset), size - Vector2(0, inset)), {"tint": skin.get("body_tint", "ffffff")})
	for strip in skin.get("strips", []):
		# [layer, piece, y offset, height]
		if strip[0] == "fill":
			_fill("ledge", strip[1], Rect2(at + Vector2(0, strip[2]), Vector2(size.x, strip[3])), {})
		else:
			_span(strip[0], strip[1], at + Vector2(0, strip[2]), size.x, strip[3], {})


func _light(l: Array) -> void:
	var opt: Dictionary = l[5] if l.size() > 5 else {}
	var color := Color.html(l[2])
	var light := PointLight2D.new()
	light.texture = _light_tex
	light.texture_scale = l[3] / 128.0
	light.color = color
	light.energy = l[4]
	light.position = Vector2(l[0], l[1])
	add_child(light)
	lights.append(light)
	var halo_size: float = opt.get("halo", 40)
	var halo: Sprite2D = null
	if halo_size > 0:
		halo = _glow(light.position, Vector2.ONE * halo_size / 128.0, color, 0.34)
	if opt.has("wet"):
		_glow(Vector2(l[0], opt["wet"] + 34), Vector2(0.11, 0.42), color, 0.3)
		_glow(Vector2(l[0] + 3, opt["wet"] + 26), Vector2(0.28, 0.2), color, 0.16)
	if opt.get("flicker", false):
		_flicker.append([light, light.energy, l[0], halo, 0.34])


func _glow(at: Vector2, size: Vector2, color: Color, alpha: float) -> Sprite2D:
	var g := Sprite2D.new()
	g.texture = _light_tex
	g.material = _add
	g.scale = size
	g.position = at
	g.modulate = Color(color, alpha)
	_layers["near"].add_child(g)
	return g


func _make_light_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.18, 0.45, 0.75, 1.0])
	g.colors = PackedColorArray([Color.WHITE, Color(0.72, 0.72, 0.72), Color(0.28, 0.28, 0.28), Color(0.07, 0.07, 0.07), Color.BLACK])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	return t
