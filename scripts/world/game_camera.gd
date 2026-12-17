class_name GameCamera
extends Camera2D
## Follows the hero with a little look-ahead, and shakes on big hits.

@export var target: Node2D
@export var look_ahead := 28.0

var _shake := 0.0
var _shake_time := 0.0
var _ahead := 0.0


func _ready() -> void:
	add_to_group(&"game_camera")
	position_smoothing_enabled = true
	position_smoothing_speed = 7.0
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS


func _physics_process(delta: float) -> void:
	if target == null:
		return
	var facing: int = target.get("facing") if target.get("facing") != null else 1
	_ahead = move_toward(_ahead, look_ahead * facing, 90.0 * delta)
	global_position = target.global_position + Vector2(_ahead, -40)
	if _shake_time > 0.0:
		_shake_time -= delta
		offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
	else:
		offset = Vector2.ZERO


func shake(strength: float, duration: float) -> void:
	_shake = maxf(strength, _shake if _shake_time > 0.0 else 0.0)
	_shake_time = maxf(duration, _shake_time)


func snap_to_target() -> void:
	if target:
		global_position = target.global_position + Vector2(0, -40)
		reset_smoothing()
