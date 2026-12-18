class_name RiotTrooper
extends Enemy
## Archon riot trooper: a tall front-facing Aegis wall and a baton. Light hits
## from the front glance off. It turns slowly, so the answers are to jump over
## it and hit its back, or break the wall with a heavy or Flame Dash, which
## leaves it reeling for a long stagger.

@export var turn_delay := 0.7
@export var jab_range := 44.0
@export var charge_range := 190.0

var _jab := EnemyMove.make(&"attack", {
	"windup": 0.3, "active": 0.15, "recovery": 0.45, "cooldown": 1.0,
	"hitbox": Rect2(6, -52, 40, 30), "damage": 9, "knockback": Vector2(150, -60),
})
var _charge := EnemyMove.make(&"shield_charge", {
	"windup": 0.65, "active": 0.45, "recovery": 0.6, "cooldown": 2.4, "armour": true,
	"hitbox": Rect2(4, -60, 34, 58), "damage": 12, "knockback": Vector2(260, -140),
	"hitstun": 0.5, "lunge": 260.0, "shake": 3.0,
})
var _behind_time := 0.0


func _think(delta: float) -> void:
	var target := find_target()
	if target == null:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		return
	var to := target.global_position - global_position
	var dx := absf(to.x)
	if dx > sight_range or absf(to.y) > 90.0:
		state = State.IDLE
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"guard")
		return
	# Slow to turn: the hero gets a moment behind the wall.
	var wants := 1 if to.x > 0.0 else -1
	if wants != facing:
		_behind_time += delta
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"guard")
		if _behind_time >= turn_delay:
			facing = wants
			_behind_time = 0.0
		return
	_behind_time = 0.0
	if dx <= jab_range and absf(to.y) < 30.0:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"guard")
		if _cooldown <= 0.0:
			start_move(_jab)
	elif dx <= charge_range and dx > 90.0 and absf(to.y) < 30.0 and _cooldown <= 0.0 and randf() < 0.02:
		start_move(_charge)
	else:
		state = State.CHASE
		velocity.x = move_toward(velocity.x, walk_speed * facing, 600.0 * delta)
		_play(&"walk")


func _active_tick(move: EnemyMove, delta: float) -> void:
	if move == _charge:
		velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
