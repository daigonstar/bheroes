class_name Trooper
extends Enemy
## Archon Syndicate trooper. Baton up close; with `rifle` on it also fires
## pulse-rifle bursts from range. With aegis_max above 0 its forearm Aegis
## snaps on whenever the hero gets close (it drops while it swings, so the
## answer is to bait the swing, or break the field with a heavy or Flame Dash).
## With passive on, it's a training dummy.

## Height of the rifle's barrel in the art. Passes over a crouching hero.
const MUZZLE_Y := -46.0

@export var rifle := false
@export var attack_range := 40.0
@export var attack_cooldown := 1.2
@export var windup_time := 0.35
## Close enough for the Aegis to snap on.
@export var aegis_range := 90.0
## The baton swing. Timing comes from windup_time; hitbox and hit from here.
@export var attack: AttackData

var _baton: EnemyMove
var _burst: EnemyMove
var _shots_left := 0
var _shot_timer := 0.0


func _ready() -> void:
	super._ready()
	_baton = EnemyMove.make(&"attack", {
		"windup": windup_time, "active": 0.2, "recovery": 0.35, "cooldown": attack_cooldown,
	})
	if attack:
		_baton.hitbox = attack.hitbox
		_baton.damage = attack.damage
		_baton.knockback = attack.knockback
		_baton.hitstun = attack.hitstun
		_baton.hitstop = attack.hitstop
		_baton.shake = attack.shake
	_burst = EnemyMove.make(&"shoot", {
		"windup": 0.5, "active": 0.5, "recovery": 0.4, "cooldown": 1.8,
	})


func _physics_process(delta: float) -> void:
	aegis_raised = not passive and state in [State.IDLE, State.CHASE, State.HURT] and _target_near(aegis_range)
	super._physics_process(delta)


func _target_near(dist: float) -> bool:
	var t := find_target()
	return t != null and absf(t.global_position.x - global_position.x) < dist \
		and absf(t.global_position.y - global_position.y) < 60.0


func _think(delta: float) -> void:
	var target := find_target()
	if passive or target == null:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		return
	var to := target.global_position - global_position
	var dx := absf(to.x)
	if dx > sight_range or absf(to.y) > 90.0:
		state = State.IDLE
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		return
	face(target)
	if dx <= attack_range and absf(to.y) < 30.0:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"guard" if aegis_up() else &"idle")
		if _cooldown <= 0.0:
			start_move(_baton)
	elif rifle and dx > 110.0 and absf(to.y) < 60.0:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		if _cooldown <= 0.0:
			start_move(_burst)
	else:
		state = State.CHASE
		velocity.x = move_toward(velocity.x, walk_speed * facing, 600.0 * delta)
		_play(&"walk")


func _move_started(move: EnemyMove) -> void:
	if move == _burst:
		_shots_left = 3
		_shot_timer = 0.0


func _active_tick(move: EnemyMove, delta: float) -> void:
	if move != _burst or _shots_left <= 0:
		return
	_shot_timer -= delta
	if _shot_timer <= 0.0:
		_shot_timer = 0.15
		_shots_left -= 1
		var muzzle := global_position + Vector2(facing * 26, MUZZLE_Y)
		Bolt.fire(get_parent(), muzzle, Vector2(facing * 230, 0), {"damage": 6, "source": self})
