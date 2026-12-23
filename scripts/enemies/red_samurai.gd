class_name RedSamurai
extends Enemy
## Red Circuit samurai: quick, light, running stolen reflex ware. Between
## attacks it settles into a stance (the blade glints). Light hits from the
## front are turned aside and answered at once, so wait the stance out, get
## behind it, or break it with a heavy or Flame Dash, which leaves it reeling.
##
## Moveset
##   cut_1/2/3   three-cut string, the third knocks away
##   dash_cut    a long lunge from range, telegraphed low
##   riposte     instant answer to a hit on the stance

const RED := Color(1.0, 0.36, 0.32)

@export var close_range := 46.0
@export var stance_time := 1.0
@export var stance_break_stagger := 1.5

var in_stance := false
var _stance := 0.0
var _queue: Array[EnemyMove] = []
var _cut_1 := EnemyMove.make(&"cut_1", {
	"windup": 0.34, "active": 0.1, "recovery": 0.08, "cooldown": 0.0,
	"hitbox": Rect2(4, -52, 48, 40), "damage": 7, "knockback": Vector2(90, -30),
})
var _cut_2 := EnemyMove.make(&"cut_2", {
	"windup": 0.16, "active": 0.1, "recovery": 0.08, "cooldown": 0.0,
	"hitbox": Rect2(4, -50, 50, 40), "damage": 7, "knockback": Vector2(90, -30),
})
var _cut_3 := EnemyMove.make(&"cut_3", {
	"windup": 0.28, "active": 0.14, "recovery": 0.55, "cooldown": 0.9,
	"hitbox": Rect2(2, -58, 56, 54), "damage": 11, "knockback": Vector2(230, -130), "shake": 3.0,
})
var _dash_cut := EnemyMove.make(&"dash_cut", {
	"windup": 0.5, "active": 0.3, "recovery": 0.6, "cooldown": 1.3,
	"hitbox": Rect2(-6, -46, 54, 40), "damage": 10, "knockback": Vector2(200, -120), "lunge": 420.0,
})
var _riposte := EnemyMove.make(&"riposte", {
	"windup": 0.12, "active": 0.12, "recovery": 0.45, "cooldown": 0.7, "armour": true,
	"hitbox": Rect2(2, -54, 54, 46), "damage": 9, "knockback": Vector2(180, -90),
})


func _think(delta: float) -> void:
	if not _queue.is_empty():
		start_move(_queue.pop_front())
		return
	var target := find_target()
	var to := target.global_position - global_position if target else Vector2.INF
	if target == null or absf(to.x) > sight_range or absf(to.y) > 110.0:
		state = State.IDLE
		in_stance = false
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		return
	var dx := absf(to.x)
	face(target)
	if in_stance:
		_stance -= delta
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"guard")
		if _stance <= 0.0:
			in_stance = false
			_attack(dx)
	elif _cooldown > 0.0 or dx > 170.0:
		state = State.CHASE
		var speed := walk_speed if dx > close_range else 0.0
		velocity.x = move_toward(velocity.x, speed * facing, 700.0 * delta)
		_play(&"walk" if speed > 0.0 else &"idle")
	else:
		in_stance = true
		_stance = stance_time * randf_range(0.7, 1.2)


func _attack(dx: float) -> void:
	if dx <= close_range + 14.0:
		_queue = [_cut_2, _cut_3]
		start_move(_cut_1)
	else:
		start_move(_dash_cut)


func take_hit(hit: HitInfo) -> bool:
	if in_stance and state in [State.IDLE, State.CHASE] and hit_from_front(hit):
		in_stance = false
		if not hit.breaks_aegis and not hit.launches:
			_since_hit = 0.0
			Sfx.play_at(&"parry", global_position)
			AttackFx.guard_impact(get_parent(), global_position + Vector2(facing * 16, -34), RED, 14.0)
			start_move(_riposte)
			return true
		super.take_hit(hit)
		stagger(stance_break_stagger)
		return true
	return super.take_hit(hit)


func stagger(time: float) -> void:
	_queue.clear()
	in_stance = false
	super.stagger(time)


func _enter(new_state: State) -> void:
	if new_state in [State.HURT, State.LAUNCHED, State.DEAD]:
		_queue.clear()
		in_stance = false
	super._enter(new_state)


func _active_tick(move: EnemyMove, delta: float) -> void:
	if move.lunge != 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)


func move_color(_move: EnemyMove) -> Color:
	return RED


func _draw() -> void:
	super._draw()
	if in_stance:  # the glint along the blade
		var x := facing * 14.0
		var t := fposmod(_state_time * 1.8, 1.0)
		draw_line(Vector2(x, -16), Vector2(x + facing * 6, -50), Color(RED, 0.5), 1.0)
		var p := Vector2(x, -16).lerp(Vector2(x + facing * 6, -50), t)
		draw_line(p + Vector2(-4, 0), p + Vector2(4, 0), Color(1, 0.95, 0.9), 1.0)
		draw_line(p + Vector2(0, -4), p + Vector2(0, 4), Color(1, 0.95, 0.9), 1.0)
