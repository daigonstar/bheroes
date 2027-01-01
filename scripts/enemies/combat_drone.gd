class_name CombatDrone
extends Enemy
## Archon combat drone. Hovers above and to the side of the hero and fires a
## slow pulse bolt. When hit and it survives, it dives at the hero, crashes
## and lies sparking for a moment: the moment to finish it. Air attacks and
## launchers reach it where it hovers.

## How high up the hero it aims: the head, so the bolt comes down over a crouch.
const AIM_Y := -48.0

@export var hover_height := 86.0
@export var hover_side := 110.0
@export var fly_speed := 90.0

var _shot := EnemyMove.make(&"shoot", {
	"windup": 0.55, "active": 0.1, "recovery": 0.35, "cooldown": 2.2,
})
var _dive := EnemyMove.make(&"dive", {
	"windup": 0.35, "active": 0.9, "recovery": 1.1, "cooldown": 1.2,
	"hitbox": Rect2(-14, -14, 28, 28), "damage": 10, "knockback": Vector2(160, -120),
	"hitstun": 0.4,
})
var _dive_dir := Vector2.ZERO
var _wants_dive := false
var _bob := 0.0


func _ready() -> void:
	uses_gravity = false
	super._ready()
	_bob = randf() * TAU


func _physics_process(delta: float) -> void:
	_bob += delta
	# Flies while it can; falls when knocked out of the air or crashed.
	uses_gravity = state in [State.LAUNCHED, State.DOWN, State.DEAD] or (state == State.RECOVER and current_move == _dive)
	super._physics_process(delta)


func _think(delta: float) -> void:
	var target := find_target()
	if target == null:
		velocity = velocity.move_toward(Vector2.ZERO, 300.0 * delta)
		_play(&"hover")
		return
	var to := target.global_position - global_position
	if to.length() > sight_range * 1.6:
		state = State.IDLE
		velocity = velocity.move_toward(Vector2(0, sin(_bob * 2.0) * 10.0), 300.0 * delta)
		_play(&"hover")
		return
	face(target)
	if _wants_dive:
		_wants_dive = false
		start_move(_dive)
		return
	state = State.CHASE
	var side := -signf(to.x) if absf(to.x) > 8.0 else 1.0
	var spot := target.global_position + Vector2(side * hover_side, -hover_height + sin(_bob * 2.2) * 6.0)
	var want := (spot - global_position).limit_length(fly_speed)
	velocity = velocity.move_toward(want, 360.0 * delta)
	_play(&"hover")
	if _cooldown <= 0.0 and absf(to.x) < 220.0:
		start_move(_shot)


func _windup_tick(move: EnemyMove, delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 400.0 * delta)
	if move == _dive:
		var t := find_target()
		if t:
			_dive_dir = (t.global_position + Vector2(0, -20) - global_position).normalized()


func _move_started(move: EnemyMove) -> void:
	var t := find_target()
	if move == _shot and t:
		var muzzle := global_position + Vector2(facing * 8, 2)
		var aim := (t.global_position + Vector2(0, AIM_Y) - muzzle).normalized()
		Bolt.fire(get_parent(), muzzle, aim * 120.0, {"damage": 7, "source": self, "life": 4.0, "size": Vector2(8, 5)})
	elif move == _dive:
		if _dive_dir == Vector2.ZERO:
			_dive_dir = Vector2(facing, 0.6).normalized()
		velocity = _dive_dir * 320.0


func _active_tick(move: EnemyMove, _delta: float) -> void:
	if move == _dive:
		velocity = _dive_dir * 320.0
		if is_on_floor() or is_on_wall():
			_state_time = move.active  # crash: end the dive now
			GameFeel.shake(1.5)
			AttackFx.impact(get_parent(), global_position, Color(1, 0.7, 0.3), 14)


func _move_ended(move: EnemyMove) -> void:
	if move == _dive:
		velocity = Vector2(0, 60)
		_play(&"ko")


func _on_damaged(_hit: HitInfo) -> void:
	if current_move != _dive:
		_wants_dive = true


func _recovered() -> void:
	velocity = Vector2(0, -60)


func _launch(hit: HitInfo) -> void:
	super._launch(hit)
	_wants_dive = false
