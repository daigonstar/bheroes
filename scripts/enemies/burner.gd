class_name Burner
extends Enemy
## Syndicate burner, sent to destroy the evidence. Fire can't be guarded, so
## don't stand in front of it:
##   spray  a long tongue of flame, red flash first. Jump over or dodge behind
##   splash slings burning fuel along the floor when you keep away. Jump it
## The fuel tank on its back is the weak spot: hits from behind do double.

const FLAME := Color(1.0, 0.56, 0.22)
const TANK_DAMAGE := 2.0

@export var spray_range := 118.0

var _tick := 0.0
var _spray := EnemyMove.make(&"spray", {
	"windup": 0.6, "active": 0.9, "recovery": 0.75, "cooldown": 1.1, "unblockable": true,
})
var _splash := EnemyMove.make(&"splash", {
	"windup": 0.5, "active": 0.15, "recovery": 0.6, "cooldown": 1.5,
})


func move_color(_move: EnemyMove) -> Color:
	return FLAME


func _think(delta: float) -> void:
	var target := find_target()
	var to := target.global_position - global_position if target else Vector2.INF
	if target == null or absf(to.x) > sight_range or absf(to.y) > 100.0:
		state = State.IDLE
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		return
	face(target)
	var dx := absf(to.x)
	if _cooldown > 0.0:
		state = State.CHASE
		var back := dx < 60.0  # it wants room for the hose
		velocity.x = move_toward(velocity.x, -facing * walk_speed * 0.8 if back else 0.0, 500.0 * delta)
		_play(&"walk" if back else &"idle")
	elif dx <= spray_range * 0.85:
		start_move(_spray)
	elif dx <= 260.0 and randf() < 0.02:
		start_move(_splash)
	else:
		state = State.CHASE
		velocity.x = move_toward(velocity.x, facing * walk_speed, 600.0 * delta)
		_play(&"walk")


func _move_started(move: EnemyMove) -> void:
	_tick = 0.0
	if move == _spray:
		Sfx.play_at(&"flame_dash", global_position)
	else:
		Bolt.fire(get_parent(), global_position + Vector2(facing * 26, 0), Vector2(facing * 190, 0), {
			"ground": true, "size": Vector2(20, 24), "damage": 9, "life": 1.3, "color": FLAME,
			"knockback": Vector2(120, -160), "source": self, "sfx": &"flame_dash",
		})


## The flame reaches out over the first moments, then keeps burning.
func reach() -> float:
	return spray_range * minf(1.0, _state_time * 4.0 + 0.2)


func _active_tick(move: EnemyMove, delta: float) -> void:
	if move != _spray:
		return
	_tick -= delta
	if _tick > 0.0:
		return
	var rect := Combat.hitbox_rect(Rect2(14, -52, reach(), 34), global_position, facing)
	for box in Combat.query(get_world_2d(), rect, Combat.LAYER_HERO_HURTBOX):
		var hit := HitInfo.new()
		hit.damage = 9
		hit.knockback = Vector2(150.0 * facing, -90.0)
		hit.hitstun = 0.28
		hit.unblockable = true
		hit.facing = facing
		hit.source = self
		if box.receive(hit):
			_tick = 0.4
			AttackFx.impact(get_parent(), box.global_position + Vector2(0, -24), FLAME, 12.0, facing)


func take_hit(hit: HitInfo) -> bool:
	if state != State.DEAD and not hit_from_front(hit):
		var tank := HitInfo.new()
		for p in ["knockback", "hitstun", "launches", "hitstop", "shake", "facing", "source", "breaks_aegis", "unblockable"]:
			tank.set(p, hit.get(p))
		tank.damage = roundi(hit.damage * TANK_DAMAGE)
		AttackFx.impact(get_parent(), global_position + Vector2(-facing * 12, -40), FLAME, 24.0)
		return super(tank)
	return super(hit)


func _draw() -> void:
	super()
	if state != State.ATTACK or current_move != _spray:
		return
	# A row of flames, small at the nozzle and big at the end.
	var n := 7
	for i in n:
		var t := (i + 1.0) / n
		var at := Vector2(facing * (16.0 + reach() * t), -36.0 + sin(_state_time * 30.0 + i * 1.7) * 3.0 * t)
		var r := 3.0 + 13.0 * t
		draw_circle(at, r, Color(0.92, 0.26, 0.1, 0.55))
		draw_circle(at, r * 0.68, Color(1.0, 0.58, 0.18, 0.8))
		draw_circle(at, r * 0.34, Color(1.0, 0.94, 0.66, 0.95))
