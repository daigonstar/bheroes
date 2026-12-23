class_name Platform2D
extends Node2D
## Draws the 2x-pixel 32-bit cutaway interior room backdrops and interior
## ambient lighting. Exterior platforms and doorways live natively in the
## textured 3D set so nothing double-draws in front of the 3D geometry.

const ROOM_DIR := "res://assets/tiles/cinder_ward/rooms/"

var blocks: Array[SolidBlock] = []
var rooms: Array[Dictionary] = []

var _tex := {}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for key in [
		["room_noodle", ROOM_DIR + "noodle_room.png"],
		["room_ticket", ROOM_DIR + "ticket_room.png"],
		["room_apt", ROOM_DIR + "apt_room.png"],
	]:
		if ResourceLoader.exists(key[1]):
			_tex[key[0]] = load(key[1]) as Texture2D
	_build_room_lights()
	queue_redraw()


func _build_room_lights() -> void:
	var radial := _make_radial(128)
	for r in rooms:
		var rect: Rect2 = r["rect"]
		var col: Color = r["light"]
		for t in [0.28, 0.72]:
			var l := PointLight2D.new()
			l.texture = radial
			l.texture_scale = 2.4
			l.color = col
			l.energy = 0.85
			l.position = Vector2(lerpf(rect.position.x, rect.end.x, t), rect.position.y + rect.size.y * 0.42)
			add_child(l)


func _draw() -> void:
	for r in rooms:
		_draw_room(r)


func _draw_room(r: Dictionary) -> void:
	var rect: Rect2 = r["rect"]
	# Full-screen dark cutaway surround so exterior 3D buildings don't bleed around the room.
	draw_rect(rect.grow(360.0), Color(0.025, 0.022, 0.045, 1.0))
	var tex: Texture2D = _tex.get(r["tex"])
	if tex:
		draw_texture_rect(tex, rect, false)
	else:
		draw_rect(rect, Color(0.14, 0.12, 0.18))
	draw_rect(rect.grow(2.0), Color(0.26, 0.24, 0.34, 0.95), false, 2.0)


func _make_radial(size: int) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := size * 0.5
	for y in size:
		for x in size:
			var d := clampf(Vector2(x + 0.5 - c, y + 0.5 - c).length() / c, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, pow(1.0 - d, 1.6)))
	return ImageTexture.create_from_image(img)
