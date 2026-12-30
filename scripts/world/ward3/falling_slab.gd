@tool
class_name FallingSlab
extends Node2D
## A piece of the avenue that keeps coming down and going back up, because time
## can't settle on whether it has fallen. It hurts whoever it lands on. A
## StasisPocket that holds it stops it where it is. Place the node on the floor
## it lands on.

const STONE := Color(0.36, 0.34, 0.38)
## The model is 1.5 m wide and 1 m tall.
const MODEL_SIZE := Vector2(60, 40)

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
var _model: Node3D


func _ready() -> void:
	z_index = 3
	_clock = phase_offset
	if not Engine.is_editor_hint():
		_add_model.call_deferred()


func _add_model() -> void:
	_model = Ward3Model.add(self, "slab")
	if _model:
		_model.scale = Vector3(size.x / MODEL_SIZE.x, size.y / MODEL_SIZE.y, 1.0)


func _process(_delta: float) -> void:
	if _model:
		var shake := sin(_clock * 60.0) * 1.5 if is_warning() else 0.0
		Ward3Model.move(_model, global_position + Vector2(shake, -height()))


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
		draw_line(Vector2(-size.x / 2.0, -1), Vector2(size.x / 2.0, -1), Color(StasisPocket.EMERALD, 0.9), 2.0)
	if _model == null:
		draw_rect(Rect2(-size.x / 2.0, at - size.y, size.x, size.y), STONE)
