class_name ChoirBell
extends Node2D
## One of the two resonators beside the Loom shrine: a glass bell in a steel
## frame. While the Arch-Cantor sings, a bell that glows can be struck, and that
## breaks the chant. The fight makes them (choir_trap.gd).

signal struck(bell: ChoirBell)

const SIPHON := Color(0.74, 0.5, 1.0)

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
	var steel := Color(0.3, 0.3, 0.4)
	var dark := Color(0.09, 0.08, 0.14)
	for x in [-22, 18]:
		draw_rect(Rect2(x, -78, 5, 78), dark)
		draw_rect(Rect2(x + 1, -78, 2, 78), steel)
	draw_rect(Rect2(-24, -82, 48, 6), dark)
	draw_rect(Rect2(-23, -81, 46, 2), steel)
	if broken:
		for p: Vector2 in [Vector2(-12, -3), Vector2(-3, -5), Vector2(7, -3)]:
			draw_colored_polygon(PackedVector2Array([p, p + Vector2(6, 3), p + Vector2(1, 4)]), Color(0.7, 0.66, 0.9))
		return
	var sway := sin(_t * 26.0) * 5.0 * _shake
	var glass := Color(0.62, 0.6, 0.86, 0.75)
	if ringing:
		var beat := 0.5 + 0.5 * sin(_t * 11.0)
		glass = Color(0.86, 0.66, 1.0, 0.95)
		for k in 2:
			draw_arc(Vector2(0, -44), 30.0 + 8.0 * beat + k * 9.0, 0.0, TAU, 30, Color(SIPHON, 0.7 - k * 0.3), 2.0)
		# An arrow over it, so the eye finds it from across the hall.
		var y := -100.0 - 4.0 * beat
		draw_colored_polygon(PackedVector2Array([Vector2(-7, y - 9), Vector2(7, y - 9), Vector2(0, y)]), Color(1, 0.95, 1.0))
	draw_line(Vector2(0, -78), Vector2(sway * 0.4, -66), steel, 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-6 + sway * 0.5, -66), Vector2(6 + sway * 0.5, -66),
		Vector2(11 + sway, -36), Vector2(15 + sway, -24), Vector2(-15 + sway, -24), Vector2(-11 + sway, -36)]), glass)
	draw_line(Vector2(-4 + sway * 0.6, -62), Vector2(-9 + sway, -32), Color(1, 1, 1, 0.8), 1.0)
	draw_rect(Rect2(-15 + sway, -25, 30, 2), Color(1, 1, 1, 0.55))
