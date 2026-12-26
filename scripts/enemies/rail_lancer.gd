class_name RailLancer
extends Enemy
## Red Circuit rail-lancer: holds a high spot and snipes. A thin red line
## follows you, locks for a moment (it turns bright), then the shot lands along
## it at once. Step off the line, dodge or guard. Up close it only has a shove.

const RED := Color(1.0, 0.36, 0.32)

@export var range_max := 460.0
@export var range_min := 60.0
@export var lock_time := 0.32
@export var shot_damage := 14

var _aim := Vector2.LEFT
var _shot := EnemyMove.make(&"shoot", {"windup": 1.15, "active": 0.25, "recovery": 0.7, "cooldown": 1.7})
var _shove := EnemyMove.make(&"attack", {
	"windup": 0.35, "active": 0.12, "recovery": 0.45, "cooldown": 1.0,
	"hitbox": Rect2(4, -50, 40, 36), "damage": 6, "knockback": Vector2(260, -100),
})


func _think(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	_play(&"idle")
	var target := find_target()
	if target == null:
		return
	var to := target.global_position - global_position
	if to.length() > range_max:
		return
	face(target)
	if _cooldown > 0.0:
		return
	if absf(to.x) < range_min and absf(to.y) < 40.0:
		start_move(_shove)
	elif absf(to.y) < 220.0:
		start_move(_shot)


## The end of the barrel, pulled back if a wall is in the way.
func muzzle() -> Vector2:
	var grip := global_position + Vector2(0, -40)
	return RailBeam.end_point(self, grip, Vector2(facing, 0), 52.0)


func is_locked() -> bool:
	return state == State.WINDUP and current_move == _shot and _state_time > _shot.windup - lock_time


func _windup_tick(move: EnemyMove, _delta: float) -> void:
	if move != _shot or is_locked():
		return
	var target := find_target()
	if target:
		face(target)
		_aim = (target.global_position + Vector2(0, -28) - muzzle()).normalized()


func _move_started(move: EnemyMove) -> void:
	if move == _shot:
		RailBeam.fire(get_parent(), muzzle(), _aim, range_max + 80.0, self, shot_damage)


func move_color(_move: EnemyMove) -> Color:
	return RED


func _draw() -> void:
	super._draw()
	if state == State.WINDUP and current_move == _shot:
		var from := muzzle()
		var end := RailBeam.end_point(self, from, _aim, range_max + 80.0)
		var a := 0.95 if is_locked() else 0.4
		draw_line(from - global_position, end - global_position, Color(RED, a), 2.0 if is_locked() else 1.0)
		draw_circle(from - global_position, 2.0 + 3.0 * _state_time / _shot.windup, Color(RED, 0.8))
