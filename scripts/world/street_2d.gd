class_name Street2D
extends Node2D
## The 2D part of a detailed 3D zone: only the foreground, plus the light the
## 2D heroes need.
##  - Foreground: things overhead and dark clutter along the bottom edge, from
##    Robb's tile set, scrolling faster than the play plane. Each style
##    (STYLES below) picks its own pieces.
##  - Lights: a PointLight2D for every 3D lamp near the play plane, so heroes
##    and enemies pick up the same colours as the walls; soft cones under the
##    street lamps.

const TILES := "res://assets/tiles/cinder_ward/"
const PPM := 40.0
## Only lamps this close to the play plane (metres) light the 2D layer.
const LAMP_DEPTH := 2.0
const CONE_SIZE := Vector2i(112, 130)
const STREAK_SIZE := Vector2i(72, 120)
## Styles with a wet road in front of the kerb, for the lights to shine on.
const WET: Array[String] = ["street", "residential", "yard"]

@export var x_start := -64.0
@export var x_end := 1500.0
## Which set of foreground pieces to use: one of the names in STYLES.
@export var style := "street"
## Floor height of the zone (game pixels); foreground pieces sit around it.
@export var ground := 0.0
## Lights shine on the road in front of the kerb, when the style has one (WET).
@export var wet_road := true

const STYLES := {
	"street": {"top": ["cables_a", "cables_b"], "bottom": ["trash_can", "crates", "debris", "fence_chain", "crates"]},
	"residential": {"top": ["cables_a", "cables_b"], "bottom": ["trash_can", "crates", "fence_chain", "debris"]},
	"yard": {"top": ["cables_a", "cables_b"], "bottom": ["fence_barbed", "crates", "debris", "insulators_b"]},
	"tunnel": {"top": ["pipe_run", "tunnel_cables", "cables_hang"], "bottom": ["rubble_a", "rubble_b", "rubble_c", "rubble_d"]},
	"rooftop": {"top": [], "bottom": ["cabinets", "smoke_vent"]},
	"crane": {"top": ["cables_a", "cables_b"], "bottom": []},  # open drop below: nothing to hide it
	"bare": {"top": [], "bottom": []},  # only the light on the heroes
	"slaughterhouse": {"top": [], "bottom": ["trash_can", "crates"]},
}

var lamps: Array = []

var _light_tex: Texture2D
static var _cone: Texture2D
static var _streak: Texture2D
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
		if absf(p.z) > LAMP_DEPTH or at.x < x_start - 60 or at.x >= x_end + 60:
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
		if wet_road and style in WET and at.y > ground - 260.0 and at.y < ground:
			_add_reflection(at.x, l.light_color, l.light_energy * 0.3)


## Lamplight falling through the rain: brightest in the middle and gone at the edges.
func _add_cone(head: Vector2) -> void:
	var cone := Sprite2D.new()
	cone.texture = _cone_texture()
	cone.position = head + Vector2(0, CONE_SIZE.y / 2.0)
	cone.modulate = Color(1, 0.8, 0.5, 0.26)
	cone.material = _glow_mat
	cone.z_index = 2
	add_child(cone)


static func _cone_texture() -> Texture2D:
	if _cone == null:
		var img := Image.create(CONE_SIZE.x, CONE_SIZE.y, false, Image.FORMAT_RGBA8)
		for y in CONE_SIZE.y:
			var down := (y + 0.5) / CONE_SIZE.y
			var half := lerpf(9.0, CONE_SIZE.x * 0.5, down)
			for x in CONE_SIZE.x:
				var side := absf(x + 0.5 - CONE_SIZE.x * 0.5) / half
				img.set_pixel(x, y, Color(1, 1, 1, pow(maxf(1.0 - side, 0.0), 0.8) * pow(1.0 - down, 1.3) * smoothstep(0.0, 0.05, down)))
		_cone = ImageTexture.create_from_image(img)
	return _cone


## A light on a wet road: a broken streak of its colour under the kerb.
func _add_reflection(x: float, colour: Color, strength: float) -> void:
	var streak := Sprite2D.new()
	streak.texture = _streak_texture()
	streak.position = Vector2(x, ground + 24.0 + STREAK_SIZE.y / 2.0)
	streak.modulate = Color(colour, clampf(strength, 0.0, 1.0))
	streak.material = _glow_mat
	streak.z_index = -1
	add_child(streak)


static func _streak_texture() -> Texture2D:
	if _streak == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var img := Image.create(STREAK_SIZE.x, STREAK_SIZE.y, false, Image.FORMAT_RGBA8)
		for y in range(0, STREAK_SIZE.y, 2):  # ripples two pixels tall, wider as they come closer
			var down := float(y) / STREAK_SIZE.y
			var half := lerpf(7.0, STREAK_SIZE.x * 0.42, down) * rng.randf_range(0.45, 1.0)
			var mid := STREAK_SIZE.x * 0.5 + rng.randf_range(-5.0, 5.0) * (0.4 + down)
			var a := rng.randf_range(0.35, 1.0) * pow(1.0 - down, 1.2)
			for x in STREAK_SIZE.x:
				var side := absf(x + 0.5 - mid) / half
				var c := Color(1, 1, 1, a * maxf(1.0 - side * side, 0.0))
				img.set_pixel(x, y, c)
				img.set_pixel(x, y + 1, c)
		_streak = ImageTexture.create_from_image(img)
	return _streak


# ------------------------------------------------------------------ foreground

func _build_foreground() -> void:
	var fg := Parallax2D.new()
	fg.name = "Foreground"
	fg.scroll_scale = Vector2(1.25, 1.1)
	fg.z_index = 20
	add_child(fg)
	var pieces: Dictionary = STYLES.get(style, STYLES["street"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(style)
	# The foreground layer scrolls 1.25x, so its x range is scaled to match.
	var fx0 := x_start * 1.25
	var fx1 := x_end * 1.25
	var top: Array = pieces["top"]
	var x := fx0 + rng.randf_range(0, 80)
	while not top.is_empty() and x < fx1:
		var spr := _sprite(top[rng.randi() % top.size()])
		spr.position = Vector2(x, ground * 1.1 + rng.randf_range(-310, -240)).round()
		spr.flip_h = rng.randf() < 0.5
		spr.modulate = Color(0.3, 0.28, 0.34)
		fg.add_child(spr)
		x += spr.texture.get_width() + rng.randf_range(40, 220)
	var bottom: Array = pieces["bottom"]
	x = fx0 + 120.0
	var i := 0
	var y_off := 232.0 if style == "rooftop" else 196.0
	while not bottom.is_empty() and x < fx1 - 40.0:
		var spr := _sprite(bottom[i % bottom.size()])
		spr.position = Vector2(x, ground * 1.1 + y_off - spr.texture.get_height() * 0.8).round()
		spr.flip_h = rng.randf() < 0.5
		spr.modulate = Color(0.16, 0.15, 0.2)
		fg.add_child(spr)
		x += rng.randf_range(340, 560) if style == "rooftop" else rng.randf_range(260, 480)
		i += 1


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
