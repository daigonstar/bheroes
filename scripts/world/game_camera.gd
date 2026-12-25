class_name GameCamera
extends Camera2D
## Follows the hero with a little look-ahead, and shakes on big hits.

@export var target: Node2D
@export var look_ahead := 28.0

## How fast the camera comes back after a kick. Higher is snappier.
const KICK_RETURN := 16.0

var _shake := 0.0
var _shake_time := 0.0
var _shake_length := 0.15
var _kick := Vector2.ZERO
var _last_ms := 0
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


## Shaking runs on the wall clock: the hardest part of a shake belongs inside the
## hit-stop, when the game's own clock has all but stopped.
func _process(_delta: float) -> void:
	var now := GameFeel.now()
	var passed := minf((now - _last_ms) / 1000.0, 0.05)
	_last_ms = now
	if get_tree().paused:
		return
	var at := Vector2.ZERO
	if _shake_time > 0.0:
		_shake_time -= passed
		var left := clampf(_shake_time / _shake_length, 0.0, 1.0)
		at = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake * (0.3 + 0.7 * left)
	_kick *= exp(-KICK_RETURN * passed)
	if _kick.length() < 0.3:
		_kick = Vector2.ZERO
	offset = at + _kick


func shake(strength: float, duration: float) -> void:
	_shake = maxf(strength, _shake if _shake_time > 0.0 else 0.0)
	_shake_time = maxf(duration, _shake_time)
	_shake_length = maxf(_shake_time, 0.01)


## A shove in one direction. The strongest one wins, so ten hits at once don't
## throw the view across the street.
func kick(push: Vector2) -> void:
	if push.length() > _kick.length():
		_kick = push


func snap_to_target() -> void:
	if target:
		global_position = target.global_position + Vector2(0, -40)
		reset_smoothing()
