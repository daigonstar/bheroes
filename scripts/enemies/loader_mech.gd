class_name LoaderMech
extends Enemy
## A Syndicate cargo loader with a driver who has been told to break things.
## Heavy, so ordinary hits don't move it. Three moves:
##   swing   the big arm, parry it
##   stomp   shakes the floor both ways, jump it
##   haul    lowers its head and charges until something stops it. Let it run
##           into a wall or a stack and it stays down long enough to take apart

const SPARK := Color(1.0, 0.72, 0.3)

@export var swing_range := 66.0

var _last: StringName = &""
var _swing := EnemyMove.make(&"swing", {
	"windup": 0.6, "active": 0.18, "recovery": 0.7, "cooldown": 1.1, "armour": true,
	"hitbox": Rect2(4, -86, 72, 48), "damage": 16, "knockback": Vector2(250, -170),
	"launches": true, "hitstop": 0.1, "shake": 3.5,
})
var _stomp := EnemyMove.make(&"stomp", {
	"windup": 0.75, "active": 0.15, "recovery": 0.85, "cooldown": 1.4, "armour": true,
	"hitbox": Rect2(-34, -34, 72, 34), "damage": 14, "knockback": Vector2(150, -220),
	"launches": true, "shake": 5.0,
})
var _haul := EnemyMove.make(&"haul", {
	"windup": 0.9, "active": 1.3, "recovery": 0.7, "cooldown": 1.6, "armour": true,
	"hitbox": Rect2(-6, -80, 48, 78), "damage": 18, "knockback": Vector2(320, -210),
	"launches": true, "lunge": 330.0, "hitstop": 0.12, "shake": 5.0,
})


func move_color(_move: EnemyMove) -> Color:
	return SPARK


func _think(delta: float) -> void:
	var target := find_target()
	var to := target.global_position - global_position if target else Vector2.INF
	if target == null or absf(to.x) > sight_range or absf(to.y) > 120.0:
		state = State.IDLE
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		return
	face(target)
	var dx := absf(to.x)
	if _cooldown > 0.0:
		state = State.CHASE
		velocity.x = move_toward(velocity.x, facing * walk_speed * 0.5 if dx > swing_range else 0.0, 500.0 * delta)
		_play(&"walk" if dx > swing_range else &"idle")
	elif dx <= swing_range:
		_go(_stomp if _last == &"swing" or randf() < 0.3 else _swing)
	elif dx >= 130.0 and _last != &"haul" and randf() < 0.03:
		_go(_haul)
	elif dx <= 170.0 and randf() < 0.01:
		_go(_stomp)
	else:
		state = State.CHASE
		velocity.x = move_toward(velocity.x, facing * walk_speed, 600.0 * delta)
		_play(&"walk")


func _go(move: EnemyMove) -> void:
	_last = move.id
	start_move(move)


func _move_started(move: EnemyMove) -> void:
	if move == _stomp:
		for dir in [-1, 1]:
			Bolt.fire(get_parent(), global_position + Vector2(dir * 32, 0), Vector2(dir * 200, 0), {
				"ground": true, "size": Vector2(22, 24), "damage": 10, "life": 1.3, "color": SPARK,
				"knockback": Vector2(140, -200), "launches": true, "source": self,
				"sfx": &"shock_slam" if dir == 1 else &"",
			})
	elif move == _haul:
		Sfx.play_at(&"van_rev", global_position)


func _active_tick(move: EnemyMove, _delta: float) -> void:
	if move != _haul:
		return
	velocity.x = move.lunge * facing
	if int(_state_time * 20.0) % 3 == 0:
		GameFeel.shake(0.6, 0.05)
	if is_on_wall() and _state_time > 0.08:
		velocity.x = -facing * 70.0
		Sfx.play_at(&"van_impact", global_position)
		AttackFx.impact(get_parent(), global_position + Vector2(facing * 26, -40), SPARK, 40.0)
		GameFeel.shake(5.0, 0.3)
		stagger(2.2)
