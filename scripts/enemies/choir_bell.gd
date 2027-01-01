class_name ChoirBell
extends Node2D
## One of the two resonators beside the Loom shrine: a glass bell in a steel
## frame. While the Arch-Cantor sings, a bell that glows can be struck, and that
## breaks the chant. The fight makes them (choir_trap.gd).

signal struck(bell: ChoirBell)

const SHEET := "res://assets/textures/metro/choir_bell.png"
const FRAMES := 3
const DENSITY := 3.0
const SIPHON := Color(0.74, 0.5, 1.0)

static var _sheet: Texture2D

## Ringing with the chant: a hit counts now.
var ringing := false:
	set(v):
		ringing = v
		queue_redraw()
var broken := false

var _t := 0.0
var _shake := 0.0


func _ready() -> void:
	z_index = 1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var box := Hurtbox.new()
	box.collision_layer = Combat.LAYER_ENEMY_HURTBOX
	box.collision_mask = 0
	box.monitoring = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(46, 72)
	shape.shape = rect
	shape.position = Vector2(0, -40)
	box.add_child(shape)
	add_child(box)


func take_hit(hit: HitInfo) -> bool:
	if broken or not ringing:
		return false
	ringing = false
	_shake = 1.0
	Sfx.play_at(&"aegis_break", global_position)
	AttackFx.impact(get_parent(), global_position + Vector2(0, -44), SIPHON, 40.0, hit.facing)
	GameFeel.shake(3.0, 0.25)
	struck.emit(self)
	return true


func shatter() -> void:
	if broken:
		return
	broken = true
	ringing = false
	Sfx.play_at(&"aegis_break", global_position)
	AttackFx.impact(get_parent(), global_position + Vector2(0, -44), AstralSight.GOLD, 60.0)
	GameFeel.spark(get_parent(), global_position + Vector2(0, -44), AstralSight.STAR, 30)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	_shake = move_toward(_shake, 0.0, delta * 1.5)
	queue_redraw()


func _draw() -> void:
	if _sheet == null:
		_sheet = load(SHEET)
	if ringing:
		var beat := 0.5 + 0.5 * sin(_t * 11.0)
		for k in 2:
			draw_arc(Vector2(0, -48), 30.0 + 8.0 * beat + k * 9.0, 0.0, TAU, 30, Color(SIPHON, 0.7 - k * 0.3), 2.0)
		# An arrow over it, so the eye finds it from across the hall.
		var y := -104.0 - 4.0 * beat
		draw_colored_polygon(PackedVector2Array([Vector2(-7, y - 9), Vector2(7, y - 9), Vector2(0, y)]), Color(1, 0.95, 1.0))
	if _sheet:
		var fw := _sheet.get_width() / float(FRAMES)
		var fh := float(_sheet.get_height())
		var frame := 2 if broken else (1 if ringing else 0)
		var sway := sin(_t * 28.0) * 3.0 * _shake if not broken else 0.0
		var gw := fw / DENSITY
		var gh := fh / DENSITY
		draw_texture_rect_region(
			_sheet,
			Rect2(-gw * 0.5 + sway, -gh + 1.0, gw, gh),
			Rect2(frame * fw, 0.0, fw, fh)
		)
