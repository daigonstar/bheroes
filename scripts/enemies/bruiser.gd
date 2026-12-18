class_name Bruiser
extends Enemy
## Syndicate exo-bruiser. No Aegis, but heavy hydraulic armour: ordinary hits
## don't make it flinch, and it can't be launched. Three moves, each with its
## own answer:
##   haymaker  wide piston punch, parry it to open a counter
##   slam      ground slam that sends shockwaves both ways, jump them
##   grab      red flash, can't be guarded or parried, dodge through it

@export var punch_range := 56.0

var _haymaker := EnemyMove.make(&"haymaker", {
	"windup": 0.55, "active": 0.18, "recovery": 0.55, "cooldown": 1.1, "armour": true,
	"hitbox": Rect2(8, -84, 54, 56), "damage": 16, "knockback": Vector2(260, -170),
	"launches": true, "hitstop": 0.1, "shake": 3.5,
})
var _slam := EnemyMove.make(&"slam", {
	"windup": 0.75, "active": 0.15, "recovery": 0.8, "cooldown": 1.6, "armour": true,
	"hitbox": Rect2(-10, -40, 70, 40), "damage": 14, "knockback": Vector2(160, -220),
	"launches": true, "hitstop": 0.1, "shake": 5.0,
})
var _grab := EnemyMove.make(&"grab", {
	"windup": 0.6, "active": 0.25, "recovery": 0.7, "cooldown": 1.4, "armour": true,
	"hitbox": Rect2(4, -74, 40, 60), "damage": 18, "knockback": Vector2(-220, -280),
	"launches": true, "unblockable": true, "lunge": 170.0, "hitstop": 0.14, "shake": 4.0,
})
var _last_close: StringName = &""


## The Bruiser's hydraulic fists throw orange sparks.
func move_color(move: EnemyMove) -> Color:
	return Color(1, 0.4, 0.3) if move.unblockable else Color(1, 0.6, 0.2)


func _think(delta: float) -> void:
	var target := find_target()
	if target == null:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		return
	var to := target.global_position - global_position
	var dx := absf(to.x)
	if dx > sight_range or absf(to.y) > 100.0:
		state = State.IDLE
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		return
	face(target)
	if _cooldown > 0.0:
		state = State.CHASE
		velocity.x = move_toward(velocity.x, walk_speed * 0.5 * facing if dx > punch_range else 0.0, 600.0 * delta)
		_play(&"walk" if dx > punch_range else &"idle")
		return
	if dx <= punch_range and absf(to.y) < 40.0:
		# Mix it up so the hero can't just hold guard.
		var pick := _grab if _last_close == &"haymaker" or (randf() < 0.35 and _last_close != &"grab") else _haymaker
		_last_close = pick.id
		start_move(pick)
	elif dx <= 170.0 and randf() < 0.015:
		start_move(_slam)
	else:
		state = State.CHASE
		velocity.x = move_toward(velocity.x, walk_speed * facing, 600.0 * delta)
		_play(&"walk")


func _move_started(move: EnemyMove) -> void:
	if move == _slam:
		for dir in [-1, 1]:
			Bolt.fire(get_parent(), global_position + Vector2(dir * 30, 0), Vector2(dir * 210, 0), {
				"ground": true, "size": Vector2(22, 24), "damage": 10, "life": 1.4,
				"color": Color(1.0, 0.55, 0.2), "knockback": Vector2(140, -200), "launches": true,
				"source": self, "sfx": &"shock_slam" if dir == 1 else &"",
			})
		AttackFx.impact(get_parent(), global_position + Vector2(facing * 30, -4), Color(1, 0.6, 0.2), 30)


func _active_tick(move: EnemyMove, delta: float) -> void:
	if move == _grab:
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
