class_name Platform2D
extends Node2D
## Lights the heroes inside the rooms you can walk into, to match the lamps of
## the 3D rooms behind them (tools/blender/build_cinder_rooms.py).

var rooms: Array[Dictionary] = []


func _ready() -> void:
	var radial := _make_radial(128)
	for r in rooms:
		var rect: Rect2 = r["rect"]
		for t: float in [0.28, 0.72]:
			var l := PointLight2D.new()
			l.texture = radial
			l.texture_scale = 2.4
			l.color = r["light"]
			l.energy = 0.85
			l.position = Vector2(lerpf(rect.position.x, rect.end.x, t), rect.position.y + rect.size.y * 0.42)
			add_child(l)


func _make_radial(size: int) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := size * 0.5
	for y in size:
		for x in size:
			var d := clampf(Vector2(x + 0.5 - c, y + 0.5 - c).length() / c, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, pow(1.0 - d, 1.6)))
	return ImageTexture.create_from_image(img)
