class_name Tam
extends BossBody
## Tam, fifteen, on the high roof: his body is running somebody else's training
## and he can't stop it (Kuro's side mission, "Thirty-Two"). His bar is breath,
## not health. Nothing Kuro swings at him counts. Every blow that is blocked,
## parried or stepped out of the way of costs him some, and he slows down as it
## goes. See TamFight.

signal struck
signal tired(left: float)
signal spent

const AMBER := Color(1.0, 0.74, 0.28)

## Breath a swing costs him when it hits nothing, a guard, or a parry.
@export var cost_missed := 5
@export var cost_blocked := 8
@export var cost_parried := 13
## Breath he gets back when he's hit.
@export var catches_breath := 3

var _last := -1
var _first := EnemyMove.make(&"light1", {
	"windup": 0.36, "active": 0.12, "recovery": 0.08, "cooldown": 0.0, "lunge": 90.0,
	"hitbox": Rect2(4, -54, 52, 42), "damage": 7, "knockback": Vector2(90, -30),
})
var _second := EnemyMove.make(&"light2", {
	"windup": 0.24, "active": 0.12, "recovery": 0.08, "cooldown": 0.0, "lunge": 90.0,
	"hitbox": Rect2(4, -52, 54, 42), "damage": 7, "knockback": Vector2(90, -30),
})
var _third := EnemyMove.make(&"light3", {
	"windup": 0.34, "active": 0.16, "recovery": 0.5, "cooldown": 0.5, "lunge": 120.0,
	"hitbox": Rect2(2, -60, 58, 56), "damage": 11, "knockback": Vector2(220, -120), "shake": 3.0,
})
var _over := EnemyMove.make(&"heavy", {
	"windup": 0.6, "active": 0.16, "recovery": 0.55, "cooldown": 0.6, "lunge": 140.0,
	"hitbox": Rect2(2, -70, 60, 66), "damage": 14, "knockback": Vector2(240, -160), "shake": 3.5,
})
var _run_through := EnemyMove.make(&"ambush", {
	"windup": 0.5, "active": 0.32, "recovery": 0.45, "cooldown": 0.6, "lunge": 430.0,
	"hitbox": Rect2(-6, -50, 56, 44), "damage": 11, "knockback": Vector2(200, -110),
})
var _up := EnemyMove.make(&"rising", {
	"windup": 0.4, "active": 0.18, "recovery": 0.3, "cooldown": 0.0,
	"hitbox": Rect2(0, -84, 50, 80), "damage": 10, "knockback": Vector2(120, -160),
})


func _ready() -> void:
	super()
	last_stand_at = 0.0
	late_swings = 0.0
	sprite.scale = Vector2.ONE * SpriteSheet.load_sheet(sprite_sheet).scale


func move_color(_move: EnemyMove) -> Color:
	return AMBER


func breath() -> float:
	return float(hp) / float(max_hp)


func _think(delta: float) -> void:
	var target := find_target()
	if target == null:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		return
	# Tired legs: slower wind-ups, slower feet.
	pace = lerpf(1.4, 0.95, breath())
	if _carry_on():
		return
	face(target)
	var gap := absf(target.global_position.x - global_position.x)
	if _cooldown > 0.0 or gap > 260.0:
		state = State.CHASE
		var speed := walk_speed * lerpf(0.5, 1.0, breath()) if gap > 56.0 else 0.0
		velocity.x = move_toward(velocity.x, speed * facing, 900.0 * delta)
		_play(&"run" if speed > 0.0 else &"idle")
		sprite.speed_scale = 0.7 if speed > 0.0 else 1.0
		return
	sprite.speed_scale = 1.0
	# The form, a piece at a time: it goes round in order, the way it was taught.
	_last = (_last + 1) % 3
	if gap > 130.0:
		start_move(_run_through)
	elif _last == 0:
		_queue.assign([_second, _third])
		start_move(_first)
	elif _last == 1:
		_queue.assign([_over])
		start_move(_up)
	else:
		_queue.assign([_second, _over])
		start_move(_first)


## How the swing went, now that it's over.
func _move_ended(move: EnemyMove) -> void:
	if not move.hitbox.has_area():
		return
	var target := find_target() as HeroController
	if target == null:
		return
	if not _hit_this_move.is_empty() and target.state in [HeroController.State.HURT, HeroController.State.KNOCKDOWN, HeroController.State.DEAD]:
		return  # it landed: that costs him nothing
	_breathe(cost_blocked if not _hit_this_move.is_empty() else cost_missed)


func was_parried(by: Node2D) -> void:
	if state == State.DEAD or frozen or absf(by.global_position.x - global_position.x) > PARRY_REACH:
		return
	velocity.x = -facing * 90.0
	current_move = null
	_enter(State.IDLE)
	_cooldown = 0.35 if _queue.is_empty() else 0.0
	_breathe(cost_parried)


func _breathe(cost: int) -> void:
	if frozen or state == State.DEAD:
		return
	hp = clampi(hp - cost, 0, max_hp)
	tired.emit(breath())
	if hp <= 0:
		frozen = true
		current_move = null
		_queue.clear()
		_enter(State.IDLE)
		spent.emit()


## A hit does him no harm, and does no good.
func take_hit(hit: HitInfo) -> bool:
	if frozen or state == State.DEAD:
		return false
	Sfx.play_at(&"enemy_block", global_position)
	AttackFx.guard_impact(get_parent(), global_position + Vector2(facing * 12, -34), AMBER, float(hit.damage))
	if _since_hit > 0.4:
		_breathe(-catches_breath)
	_since_hit = 0.0
	struck.emit()
	return true
