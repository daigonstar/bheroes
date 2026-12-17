class_name Skyline
extends Node2D
## Stand-in city skyline: two parallax rows of building silhouettes with lit
## windows and haze, drawn in code until there is painted skyline art.

const WIDTH := 960
const HEIGHT := 620
const WINDOWS: Array[Color] = [Color("ffb45e"), Color("5ec8ff"), Color("b070ff"), Color("ff6f9a")]


func _ready() -> void:
	z_index = -100
	_row(0.12, Color("221c3c"), Color("3a2c5c"), 11, 90, 330, 0.10, 190)
	_row(0.3, Color("151228"), Color("2b2148"), 5, 50, 210, 0.16, 170)


func _row(scroll: float, top: Color, haze: Color, rng_seed: int, low: int, high: int, lit: float, base: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var img := Image.create(WIDTH, HEIGHT, false, Image.FORMAT_RGBA8)
	var x := 0
	while x < WIDTH:
		var w := mini(rng.randi_range(44, 104), WIDTH - x)
		var h := rng.randi_range(low, high)
		var y0 := 340 - h
		var shade := rng.randf_range(0.85, 1.15)
		for y in range(y0, HEIGHT):
			var c := top.lerp(haze, clampf((y - 60) / 300.0, 0.0, 1.0)) * shade
			c.a = 1.0
			img.fill_rect(Rect2i(x, y, w, 1), c)
		# A lighter edge and a mast give the roofline some shape.
		img.fill_rect(Rect2i(x, y0, w, 1), top.lightened(0.18))
		img.fill_rect(Rect2i(x, y0, 1, h), top.lightened(0.08))
		if rng.randf() < 0.5:
			var mx := x + rng.randi_range(6, maxi(7, w - 8))
			var mh := rng.randi_range(8, 30)
			img.fill_rect(Rect2i(mx, y0 - mh, 1, mh), top.lightened(0.1))
			img.fill_rect(Rect2i(mx, y0 - mh, 1, 1), Color("ff4040"))
		var tone := WINDOWS[rng.randi() % WINDOWS.size()]
		for wy in range(y0 + 8, 345, 9):
			for wx in range(x + 5, x + w - 6, 7):
				if rng.randf() < lit:
					img.fill_rect(Rect2i(wx, wy, 3, 4), tone.darkened(rng.randf_range(0.2, 0.6)))
		x += w
	var layer := Parallax2D.new()
	layer.scroll_scale = Vector2(scroll, scroll)
	layer.repeat_size = Vector2(WIDTH, 0)
	layer.repeat_times = 3
	add_child(layer)
	var s := Sprite2D.new()
	s.texture = ImageTexture.create_from_image(img)
	s.centered = false
	s.position = Vector2(0, base - 340)
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	s.material = mat
	layer.add_child(s)
