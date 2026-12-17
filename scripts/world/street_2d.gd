class_name Street2D
extends Node2D
## The 2D part of a detailed 3D zone (Noodle Street): only the foreground,
## plus the light the 2D heroes need.
##  - Foreground: cables overhead and dark street clutter along the bottom
##    edge, from Robb's tile set, scrolling faster than the play plane.
##  - Lights: a PointLight2D for every 3D lamp near the play plane, so heroes
##    and enemies pick up the same colours as the walls; soft cones under the
##    street lamps.

const TILES := "res://assets/tiles/cinder_ward/"
const PPM := 40.0
## Only lamps this close to the play plane (metres) light the 2D layer.
const LAMP_DEPTH := 2.0

@export var x_end := 1500.0

var lamps: Array = []

var _light_tex: Texture2D
var _glow_mat := CanvasItemMaterial.new()


func _ready() -> void:
	_glow_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_light_tex = _radial(128, 1.6)
	_build_lights()
	_build_foreground()


# ------------------------------------------------------------------ lights

func _build_lights() -> void:
	for lamp in lamps:
		var l := lamp as OmniLight3D
		if l == null or not l.is_inside_tree():
			continue
		var p := l.global_position
		var at := Vector2(p.x * PPM, -p.y * PPM)
		if absf(p.z) > LAMP_DEPTH or at.x < -100 or at.x > x_end + 100:
			continue
		var light := PointLight2D.new()
		light.texture = _light_tex
		light.texture_scale = clampf(l.omni_range * 0.32, 1.2, 3.0)
		light.color = l.light_color
		light.energy = l.light_energy * 0.75
		light.position = at
		add_child(light)
		if l.light_color.is_equal_approx(Color.html("ffc46b")):  # street lamp: add its cone
			_add_cone(at + Vector2(0, -14))


func _add_cone(head: Vector2) -> void:
	var cone := Polygon2D.new()
	cone.polygon = PackedVector2Array([head + Vector2(-8, 0), head + Vector2(8, 0), head + Vector2(46, 126), head + Vector2(-46, 126)])
	var c := Color(1, 0.8, 0.5)
	cone.vertex_colors = PackedColorArray([Color(c, 0.2), Color(c, 0.2), Color(c, 0), Color(c, 0)])
	cone.material = _glow_mat
	cone.z_index = 2
	add_child(cone)


# ------------------------------------------------------------------ foreground

func _build_foreground() -> void:
	var fg := Parallax2D.new()
	fg.name = "Foreground"
	fg.scroll_scale = Vector2(1.25, 1.1)
	fg.z_index = 20
	add_child(fg)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	# cables overhead
	var x := -40.0
	while x < x_end * 1.25:
		var spr := _sprite("cables_a" if rng.randf() < 0.5 else "cables_b")
		spr.position = Vector2(x, rng.randf_range(-310, -230)).round()
		spr.flip_h = rng.randf() < 0.5
		spr.modulate = Color(0.3, 0.28, 0.34)
		fg.add_child(spr)
		x += spr.texture.get_width() + rng.randf_range(40, 220)
	# clutter along the bottom edge, nearly black against the lit street
	var clutter := ["trash_can", "crates", "debris", "fence_chain", "crates", "trash_can"]
	x = 120.0
	var i := 0
	while x < x_end * 1.25:
		var spr := _sprite(clutter[i % clutter.size()])
		spr.position = Vector2(x, 196 - spr.texture.get_height() * 0.8).round()
		spr.flip_h = rng.randf() < 0.5
		spr.modulate = Color(0.16, 0.15, 0.2)
		fg.add_child(spr)
		x += rng.randf_range(260, 480)
		i += 1
	# A dark building edge where Noodle Street meets the yard hides the seam.
	var edge := ColorRect.new()
	edge.color = Color(0.05, 0.045, 0.08)
	edge.position = Vector2(x_end - 18, -700)
	edge.size = Vector2(44, 1000)
	edge.z_index = 15
	add_child(edge)


# ------------------------------------------------------------------ helpers

func _sprite(name: String) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.texture = load(TILES + name + ".png")
	spr.centered = false
	return spr


func _radial(size: int, falloff: float) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := size * 0.5
	for y in size:
		for x in size:
			var d := clampf(Vector2(x + 0.5 - c, y + 0.5 - c).length() / c, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, pow(1.0 - d, falloff)))
	return ImageTexture.create_from_image(img)
