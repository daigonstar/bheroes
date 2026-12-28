class_name ContainmentUnit
extends Enemy
## One of the squads Archon sent to hold the Scar. Throws canisters of slow air
## from a distance and swings a baton when you get there. After every throw it
## has to load the next one, and until it has, it just stands there: that is the
## moment to go in (Astral Sight shows the star while it winds up).

const RELOAD := 1.3

@export var near := 46.0
@export var farthest := 250.0

var _baton := EnemyMove.make(&"attack", {
	"windup": 0.42, "active": 0.2, "recovery": 0.4, "cooldown": 1.0,
	"hitbox": Rect2(8, -52, 38, 30), "damage": 11, "knockback": Vector2(150, -70),
})
var _lob := EnemyMove.make(&"lob", {
	"anim": &"shoot", "windup": 0.6, "active": 0.2, "recovery": RELOAD, "cooldown": 0.8,
})


func move_color(_move: EnemyMove) -> Color:
	return StasisPocket.EMERALD


func _think(delta: float) -> void:
	var target := find_target()
	var to := target.global_position - global_position if target else Vector2.INF
	if target == null or absf(to.x) > sight_range or absf(to.y) > 110.0:
		state = State.IDLE
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		return
	face(target)
	var dx := absf(to.x)
	if dx <= near and _cooldown <= 0.0:
		start_move(_baton)
	elif dx > near * 1.6 and dx <= farthest and _cooldown <= 0.0:
		start_move(_lob)
	elif dx > farthest:
		state = State.CHASE
		velocity.x = move_toward(velocity.x, walk_speed * facing, 600.0 * delta)
		_play(&"walk")
	else:
		state = State.CHASE
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")


func _move_started(move: EnemyMove) -> void:
	var target := find_target()
	if move != _lob or target == null:
		return
	StasisCanister.lob(get_parent(), position + Vector2(facing * 18, -48),
		Vector2(position.x + target.global_position.x - global_position.x, position.y), 0.85)


## Loading the next canister: a small bar over its head.
func _draw() -> void:
	super()
	if state == State.RECOVER and current_move == _lob:
		var t := clampf(_state_time / RELOAD, 0.0, 1.0)
		draw_rect(Rect2(-12, -80, 24, 3), Color(0.08, 0.1, 0.1, 0.8))
		draw_rect(Rect2(-12, -80, 24 * t, 3), StasisPocket.EMERALD)
