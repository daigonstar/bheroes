@tool
class_name FallingSlab
extends Node2D
## A piece of the avenue that keeps coming down and going back up, because time
## can't settle on whether it has fallen. It hurts whoever it lands on. A
## StasisPocket that holds it stops it where it is. Place the node on the floor
## it lands on.

const STONE := Color(0.36, 0.34, 0.38)
const EDGE := Color(0.62, 0.3, 0.24)

@export var size := Vector2(56, 34):
	set(v):
		size = v.max(Vector2(24, 16))
		queue_redraw()
## How high it hangs.
@export var drop := 170.0:
	set(v):
		drop = v
		queue_redraw()
@export var hang_time := 1.5
@export var warn_time := 0.6
@export var fall_time := 0.28
@export var rest_time := 0.7
@export var rise_time := 0.9
@export var phase_offset := 0.0
@export var damage := 16

var _clock := 0.0
var _hit_for := {}


func _ready() -> void:
	z_index = 3
	_clock = phase_offset


func cycle_length() -> float:
	return hang_time + warn_time + fall_time + rest_time + rise_time


func set_cycle_time(seconds: float) -> void:
	_clock = seconds
	queue_redraw()


## How far above the floor its underside is.
func height() -> float:
	var t := fposmod(_clock, cycle_length()) - hang_time - warn_time
	if t < 0.0:
		return drop
	if t < fall_time:
		return drop * (1.0 - pow(t / fall_time, 2.0))
	t -= fall_time + rest_time
	if t < 0.0:
		return 0.0
	return drop * smoothstep(0.0, 1.0, t / rise_time)


func is_falling() -> bool:
	var t := fposmod(_clock, cycle_length()) - hang_time - warn_time
	return t >= 0.0 and t < fall_time


func is_warning() -> bool:
	var t := fposmod(_clock, cycle_length()) - hang_time
	return t >= 0.0 and t < warn_time


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var was := is_falling()
	_clock += delta
	if is_falling():
		_crush()
	elif was:
		_hit_for.clear()
		Sfx.play_at(&"shock_slam", global_position)
		GameFeel.spark(get_parent(), position, STONE.lightened(0.3), 10)
	queue_redraw()


func _crush() -> void:
	var rect := Rect2(global_position + Vector2(-size.x / 2.0, -height() - size.y), size + Vector2(0, 14))
	for box in Combat.query(get_world_2d(), rect, Combat.LAYER_HERO_HURTBOX):
		if _hit_for.has(box):
			continue
		_hit_for[box] = true
		var hit := HitInfo.new()
		hit.damage = damage
		hit.unblockable = true
		hit.hitstun = 0.4
		hit.shake = 3.0
		hit.knockback = Vector2(160.0 * (1.0 if box.global_position.x > global_position.x else -1.0), -140.0)
		hit.source = self
		box.receive(hit)


func _draw() -> void:
	var at := -height()
	if Engine.is_editor_hint():
		draw_dashed_line(Vector2.ZERO, Vector2(0, -drop), StasisPocket.EMERALD, 1.0, 5.0)
		StageDraw.label(self, Vector2(-size.x / 2.0, -drop - size.y - 6), "%s (falls)" % name, StasisPocket.EMERALD)
	elif is_warning():
		at += sin(_clock * 60.0) * 1.5
		draw_line(Vector2(-size.x / 2.0, -1), Vector2(size.x / 2.0, -1), Color(StasisPocket.EMERALD, 0.9), 2.0)
	var half := size.x / 2.0
	var top := at - size.y
	var body := PackedVector2Array([Vector2(-half, top + 5), Vector2(-half + 9, top), Vector2(half - 13, top + 2), Vector2(half, top + 10),
		Vector2(half - 4, at - 6), Vector2(half - 18, at), Vector2(-half + 14, at - 3), Vector2(-half + 3, at - 9)])
	draw_colored_polygon(body, STONE)
	# The broken side shows the brick it came off.
	for row in 3:
		var y := top + 9.0 + row * 7.0
		if y < at - 6.0:
			draw_line(Vector2(-half + 6, y), Vector2(half - 7, y), EDGE.darkened(0.15 * row), 3.0)
	draw_polyline(body, Color(0.12, 0.1, 0.14), 1.0)
	draw_line(body[1], body[2], STONE.lightened(0.35), 1.0)
