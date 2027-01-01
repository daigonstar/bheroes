class_name LineCoupling
extends Node2D
## A coupling on one of the lines over the cradles in Ward Zero. While it is
## whole it feeds the Director's Aegis. Any attack cuts it; it can be hooked up
## again. The fight makes these (clinic_director_fight.gd).

signal cut(coupling: LineCoupling)

const VIOLET := Color(0.72, 0.42, 1.0)

## How far up the line goes to the ceiling.
var line_length := 220.0
var whole := true
var hp := 1

var _t := 0.0
var _swing := 0.0


var _model: StageModel


func _ready() -> void:
	z_index = 4
	StageModel.on(self, func(m: StageModel) -> void:
		_model = m
		m.turned(Vector2.ZERO, [[-16, 5], [-14, 12], [6, 12], [9, 14], [13, 14], [15, 6]], 0.2, "metal", Color(0.85, 0.88, 1.0), 12)
		m.block(Rect2(-7, -9, 14, 12), -0.13, 0.1, "metal", Color(0.2, 0.18, 0.28)))
	var box := Hurtbox.new()
	box.collision_layer = Combat.LAYER_ENEMY_HURTBOX
	box.collision_mask = 0
	box.monitoring = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(38, 44)
	shape.shape = rect
	box.add_child(shape)
	add_child(box)


func take_hit(hit: HitInfo) -> bool:
	if not whole:
		return false
	whole = false
	_swing = 1.0 * (hit.facing if hit.facing != 0 else 1)
	Sfx.play_at(&"turret_cut", global_position)
	AttackFx.impact(get_parent(), global_position, VIOLET, 26.0, hit.facing)
	GameFeel.shake(2.5, 0.2)
	cut.emit(self)
	return true


func hook_up() -> void:
	whole = true


func _process(delta: float) -> void:
	_t += delta
	_swing = move_toward(_swing, 0.0, delta * 0.5)
	queue_redraw()


func _draw() -> void:
	var top := Vector2(0, -line_length)
	var dark := Color(0.1, 0.08, 0.16)
	if whole:
		var pulse := 0.65 + 0.35 * sin(_t * 6.0)
		draw_line(top, Vector2(0, -14), Color(VIOLET, 0.25 * pulse), 8.0)
		draw_line(top, Vector2(0, -14), VIOLET * Color(1, 1, 1, 0.6 + 0.4 * pulse), 2.0)
		draw_arc(Vector2.ZERO, 22.0 + pulse * 2.0, 0.0, TAU, 24, Color(1, 1, 1, 0.35 * pulse), 1.0)
	else:
		var end := Vector2(sin(_t * 5.0) * 30.0 * _swing, -line_length * 0.45)
		draw_line(top, end, Color(0.3, 0.26, 0.4), 2.0)
		if int(_t * 9.0) % 7 == 0:
			draw_rect(Rect2(end - Vector2(2, 2), Vector2(4, 4)), Color(0.9, 0.8, 1.0))
	if _model == null:
		draw_rect(Rect2(-12, -14, 24, 28), dark)
		draw_rect(Rect2(-10, -12, 20, 24), Color(0.86, 0.9, 0.96) if whole else Color(0.42, 0.43, 0.52))
		draw_rect(Rect2(-10, 6, 20, 6), Color(0.6, 0.65, 0.76) if whole else Color(0.3, 0.3, 0.38))
		draw_rect(Rect2(-6, -8, 12, 10), dark)
	draw_rect(Rect2(-4, -6, 8, 6), VIOLET if whole else Color(0.3, 0.12, 0.14))
