class_name Street2D
extends Node2D
## Noodle Street's 2D layers over the 3D buildings, built from Robb's Cinder
## Ward tile set (sliced by tools/slice_cinder_tiles.py into assets/tiles/):
##  - Facade: shopfronts, signs, lanterns and wall clutter glued to the 3D
##    walls. It scrolls at the facade's parallax rate, so it stays on the walls.
##  - Plane: the pavement and road, every platform the hero stands on, lamps
##    and props.
##  - Foreground: cables passing in front of the hero.
## Lights are PointLight2D with glow sprites, so heroes pick up the colours.

const TILES := "res://assets/tiles/cinder_ward/"
const PPM := 40.0
const CAMERA_DISTANCE := 12.0
const FACADE_DEPTH := 2.5
## Where the kerb tiles start: their lip lines up with the floor at y = 0.
const CURB_TOP := -30.0
const ROAD_TOP := 50.0

@export var x_end := 1500.0

var solids: Array = []

var _light_tex: Texture2D
var _glow_mat := CanvasItemMaterial.new()


func _ready() -> void:
	_glow_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_light_tex = _radial(128, 1.6)
	_build_facade()
	_build_plane()
	_build_foreground()


# ------------------------------------------------------------------ facade

func _build_facade() -> void:
	var s := CAMERA_DISTANCE / (CAMERA_DISTANCE + FACADE_DEPTH)
	var layer := Parallax2D.new()
	layer.name = "Facade"
	layer.scroll_scale = Vector2(s, s)
	layer.z_index = -5
	add_child(layer)
	var view := Vector2(320, 180)
	# [piece, metres along the street, metres above the pavement (bottom edge)]
	var items := [
		["shutter_1", 0.6, 0.0], ["shutter_2", 2.6, 0.0], ["sign_kanji_orange", 3.6, 2.6],
		["ac_2", 5.6, 5.2], ["junction_a", 7.6, 1.6],
		["counter_1", 9.3, 0.0], ["counter_2", 11.3, 0.0], ["counter_3", 13.3, 0.0], ["counter_4", 15.3, 0.0],
		["lanterns", 10.2, 2.0], ["lanterns", 13.6, 2.0], ["sign_neon_red_cyan", 15.0, 3.4],
		["shutter_3", 17.6, 0.0], ["shutter_4", 19.6, 0.0], ["sign_cyan_pink", 21.2, 2.8],
		["ac_3", 19.0, 6.2],
		["shutter_1", 25.0, 0.0], ["shutter_3", 27.0, 0.0], ["sign_vent_pink", 27.6, 3.2],
		["junction_b", 29.6, 1.8], ["neon_frame", 31.2, 3.0],
		["shutter_2", 32.0, 0.0], ["shutter_4", 34.0, 0.0], ["sign_neon_orange", 36.4, 3.4],
		["ac_4", 33.4, 6.4],
	]
	var colours := {
		"sign_kanji_orange": Color(1.0, 0.5, 0.2), "sign_neon_red_cyan": Color(1.0, 0.32, 0.36),
		"sign_cyan_pink": Color(0.3, 0.92, 1.0), "sign_vent_pink": Color(1.0, 0.36, 0.75),
		"neon_frame": Color(0.45, 0.9, 1.0), "sign_neon_orange": Color(1.0, 0.56, 0.22),
		"lanterns": Color(1.0, 0.62, 0.3), "counter_2": Color(1.0, 0.75, 0.42),
	}
	for it in items:
		var tex := _tex(it[0])
		var spr := _sprite(tex)
		spr.scale = Vector2(s, s)
		var base := Vector2(it[1] * PPM, -it[2] * PPM)
		# Parallax2D shifts by the camera's top-left corner, so offset by the
		# view half-size to line up with the 3D camera, which tracks the centre.
		spr.position = (base * s + view * (1.0 - s) - Vector2(0, tex.get_height()) * s).round()
		layer.add_child(spr)
		if colours.has(it[0]):
			var c: Color = colours[it[0]]
			var size := Vector2(tex.get_width(), tex.get_height()) * s
			var centre := spr.position + size * 0.5
			var is_sign: bool = String(it[0]).begins_with("sign") or it[0] == "neon_frame"
			_add_light(layer, centre, c, 1.0 if is_sign else 0.9, 2.2)
			_add_glow(layer, centre, c, size * (1.6 if is_sign else 1.2))
			if is_sign:  # signs are emissive: draw them again, added on top
				var lit := _sprite(tex)
				lit.scale = spr.scale
				lit.position = spr.position
				lit.material = _glow_mat
				lit.modulate = Color(1, 1, 1, 0.55)
				layer.add_child(lit)


# ------------------------------------------------------------------ plane

func _build_plane() -> void:
	# Pavement with a kerb, then the wet road below it.
	var curbs := ["curb_a", "curb_b", "curb_drain", "curb_b", "curb_a", "curb_drain"]
	var x := -64.0
	var i := 0
	while x < x_end:
		var t := _tex(curbs[i % curbs.size()])
		_strip(t, Vector2(x, CURB_TOP), -4)
		x += t.get_width()
		i += 1
	var road := _tex("asphalt_puddles")
	x = -64.0
	while x < x_end:
		_strip(road, Vector2(x, ROAD_TOP), -4)
		x += road.get_width()

	for sd in solids:
		var r := Rect2(float(sd["x"]), float(sd["y"]), float(sd["w"]), float(sd["h"]))
		if r.position.x >= x_end:
			continue
		match String(sd["kind"]):
			"awning": _awning(r)
			"ac": _place("ac_1", Vector2(r.get_center().x, r.position.y - 2), -3, true)
			"balcony": _balcony(r, sd["id"] == "fire_escape_1")
			"skybridge": _skybridge(r)
			"dumpster": _place("crates", Vector2(r.get_center().x, 2), -2)
	_place("trash_can", Vector2(660, 2), -2)
	_place("stall_a", Vector2(1150, 2), -3)
	_place("crates", Vector2(1240, 2), -2)
	_place("trash_can", Vector2(300, 2), -2)
	for lx in [170.0, 760.0, 1330.0]:
		_add_lamp(lx)
	# Under the awning, the shop's warm spill on the street.
	_add_light(self, Vector2(490, -30), Color(1.0, 0.72, 0.4), 0.8, 1.6)


## Awning: two canopies side by side, legs cut off at the pavement.
func _awning(r: Rect2) -> void:
	var names := ["awning_orange", "awning_teal"]
	var x := r.get_center().x - 80.0
	for n in names:
		var t := _tex(n)
		var spr := _sprite(t)
		spr.region_enabled = true
		spr.region_rect = Rect2(0, 0, t.get_width(), minf(t.get_height(), -r.position.y + 4))
		spr.position = Vector2(x, r.position.y - 4).round()
		spr.z_index = -3
		add_child(spr)
		x += t.get_width()


## Fire-escape balcony; the walkable deck in the art is 40 px below its top.
func _balcony(r: Rect2, with_ladder: bool) -> void:
	var n := "rail_mesh_a" if with_ladder else "rail_bars_a"
	var t := _tex(n)
	var spr := _sprite(t)
	spr.position = Vector2(r.get_center().x - t.get_width() * 0.5, r.position.y - 40).round()
	spr.z_index = -3
	add_child(spr)
	if with_ladder:
		var lt := _tex("ladder_long")
		var ladder := _sprite(lt)
		ladder.position = Vector2(r.end.x - 34, r.position.y + 4)
		ladder.z_index = -4
		add_child(ladder)


## Skybridge: a run of catwalk tiles (deck 22 px below the rail tops) on posts.
func _skybridge(r: Rect2) -> void:
	var names := ["catwalk_1", "catwalk_2", "catwalk_ladder", "catwalk_1", "catwalk_3", "catwalk_2", "catwalk_1"]
	var x := r.position.x - 10.0
	var i := 0
	while x < r.end.x:
		var t := _tex(names[i % names.size()])
		var spr := _sprite(t)
		spr.position = Vector2(x, r.position.y - 22).round()
		spr.z_index = -3
		add_child(spr)
		x += t.get_width()
		i += 1
	var posts := SkybridgePosts.new()
	posts.span = r
	posts.z_index = -4
	add_child(posts)


func _place(name: String, foot: Vector2, z: int, top_anchor := false) -> void:
	var t := _tex(name)
	var spr := _sprite(t)
	var y := foot.y if top_anchor else foot.y - t.get_height()
	spr.position = Vector2(foot.x - t.get_width() * 0.5, y).round()
	spr.z_index = z
	add_child(spr)


func _strip(t: Texture2D, at: Vector2, z: int) -> void:
	var spr := _sprite(t)
	spr.region_enabled = true
	spr.region_rect = Rect2(0, 0, minf(t.get_width(), x_end - at.x), t.get_height())
	spr.position = at
	spr.z_index = z
	add_child(spr)


func _add_lamp(x: float) -> void:
	var lamp := StreetLamp.new()
	lamp.position = Vector2(x, 0)
	lamp.z_index = -2
	add_child(lamp)
	var head := Vector2(x + 22, -128)
	_add_light(self, head + Vector2(0, 40), Color(1.0, 0.8, 0.5), 1.1, 1.8)
	var cone := Polygon2D.new()
	cone.polygon = PackedVector2Array([head + Vector2(-5, 4), head + Vector2(5, 4), head + Vector2(42, 128), head + Vector2(-42, 128)])
	cone.vertex_colors = PackedColorArray([Color(1, 0.8, 0.5, 0.22), Color(1, 0.8, 0.5, 0.22), Color(1, 0.8, 0.5, 0), Color(1, 0.8, 0.5, 0)])
	cone.material = _glow_mat
	cone.z_index = 2
	add_child(cone)
	_add_glow(self, head + Vector2(0, 3), Color(1.0, 0.8, 0.5), Vector2(40, 26))


# ------------------------------------------------------------------ foreground

func _build_foreground() -> void:
	var fg := Parallax2D.new()
	fg.name = "Foreground"
	fg.scroll_scale = Vector2(1.25, 1.1)
	fg.z_index = 20
	add_child(fg)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var x := -40.0
	while x < x_end * 1.25:
		var t := _tex("cables_a" if rng.randf() < 0.5 else "cables_b")
		var spr := _sprite(t)
		spr.position = Vector2(x, rng.randf_range(-300, -220)).round()
		spr.flip_h = rng.randf() < 0.5
		spr.modulate = Color(0.32, 0.3, 0.36)  # silhouettes against the sky
		fg.add_child(spr)
		x += t.get_width() + rng.randf_range(40, 220)
	# A dark building edge where Noodle Street meets the yard hides the seam.
	var edge := ColorRect.new()
	edge.color = Color(0.05, 0.045, 0.08)
	edge.position = Vector2(x_end - 18, -700)
	edge.size = Vector2(44, 1000)
	edge.z_index = 15
	add_child(edge)


# ------------------------------------------------------------------ helpers

func _tex(name: String) -> Texture2D:
	return load(TILES + name + ".png")


func _sprite(t: Texture2D) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.texture = t
	spr.centered = false
	return spr


func _add_light(parent: Node, at: Vector2, colour: Color, energy: float, size: float) -> void:
	var light := PointLight2D.new()
	light.texture = _light_tex
	light.texture_scale = size
	light.color = colour
	light.energy = energy
	light.position = at
	parent.add_child(light)


func _add_glow(parent: Node, at: Vector2, colour: Color, size: Vector2) -> void:
	var glow := Sprite2D.new()
	glow.texture = _light_tex
	glow.material = _glow_mat
	glow.modulate = Color(colour.r, colour.g, colour.b, 0.55)
	glow.scale = size / 128.0 * 1.4
	glow.position = at
	glow.z_index = 1
	parent.add_child(glow)


func _radial(size: int, falloff: float) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := size * 0.5
	for y in size:
		for x in size:
			var d := clampf(Vector2(x + 0.5 - c, y + 0.5 - c).length() / c, 0.0, 1.0)
			var a := pow(1.0 - d, falloff)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


## Steel posts holding the skybridge up.
class SkybridgePosts extends Node2D:
	var span := Rect2()

	func _draw() -> void:
		var top := span.position.y + 30
		for px in [span.position.x + 20, span.end.x - 28]:
			draw_rect(Rect2(px, top, 8, -top), Color(0.16, 0.14, 0.15))
			draw_rect(Rect2(px, top, 2, -top), Color(0.32, 0.24, 0.2))
			draw_rect(Rect2(px - 3, top, 14, 4), Color(0.3, 0.22, 0.18))


## A street lamp: pole, arm and head.
class StreetLamp extends Node2D:
	func _draw() -> void:
		var c := Color(0.17, 0.17, 0.21)
		draw_rect(Rect2(-2, -128, 4, 128), c)
		draw_rect(Rect2(-5, -6, 10, 6), c.lightened(0.1))
		draw_rect(Rect2(-2, -130, 26, 3), c)
		draw_rect(Rect2(14, -129, 16, 5), c.lightened(0.15))
		draw_rect(Rect2(16, -124, 12, 2), Color(1.0, 0.85, 0.55))
