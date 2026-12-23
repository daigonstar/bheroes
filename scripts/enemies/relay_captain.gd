class_name RelayCaptain
extends Enemy
## The Red Circuit captain holding the Ward-7 relay, with an odachi longer
## than he is. Slow, huge arcs; the danger is standing where the blade ends.
## Get inside the swing or jump it, then punish the recovery.
##
## Moveset
##   sweep_1/2    two wide level cuts, the second turned back the other way
##   cleave       overhead chop: a shockwave runs along the roof (jump it)
##   draw_cut     sheathes, then crosses half the arena in one slash
##   leap         jumps at you and lands blade first when you keep away
##   overclock    at half health, once: burns stolen reflex ware, faster from then on

signal overclocked

const RED := Color(1.0, 0.36, 0.3)
const COPIED := ["id", "anim", "windup", "active", "recovery", "hitbox", "damage", "knockback", "hitstun",
	"launches", "unblockable", "lunge", "armour", "hitstop", "shake", "cooldown"]

@export var close_range := 84.0

var is_overclocked := false
var _queue: Array[EnemyMove] = []
var _last_pick: StringName = &""
var _sweep_1 := EnemyMove.make(&"sweep_1", {
	"windup": 0.52, "active": 0.16, "recovery": 0.16, "cooldown": 0.0,
	"hitbox": Rect2(0, -74, 104, 48), "damage": 11, "knockback": Vector2(170, -70),
})
var _sweep_2 := EnemyMove.make(&"sweep_2", {
	"windup": 0.36, "active": 0.16, "recovery": 0.8, "cooldown": 1.0,
	"hitbox": Rect2(-30, -60, 134, 44), "damage": 12, "knockback": Vector2(230, -110), "shake": 3.0,
})
var _cleave := EnemyMove.make(&"cleave", {
	"windup": 0.85, "active": 0.16, "recovery": 1.0, "cooldown": 1.1, "armour": true,
	"hitbox": Rect2(8, -110, 92, 110), "damage": 17, "knockback": Vector2(180, -250),
	"launches": true, "hitstop": 0.12, "shake": 5.0,
})
var _draw_cut := EnemyMove.make(&"draw_cut", {
	"windup": 0.75, "active": 0.42, "recovery": 0.95, "cooldown": 1.2, "armour": true,
	"hitbox": Rect2(-20, -66, 100, 58), "damage": 15, "knockback": Vector2(260, -160),
	"launches": true, "lunge": 620.0, "shake": 4.0,
})
var _leap := EnemyMove.make(&"leap", {
	"windup": 0.45, "active": 0.75, "recovery": 0.7, "cooldown": 1.0, "armour": true,
	"hitbox": Rect2(-24, -56, 78, 62), "damage": 13, "knockback": Vector2(200, -170), "shake": 3.5,
})
var _roar := EnemyMove.make(&"overclock", {
	"windup": 1.0, "active": 0.3, "recovery": 0.3, "cooldown": 0.4, "armour": true,
})


func _think(delta: float) -> void:
	if not _queue.is_empty():
		start_move(_queue.pop_front())
		return
	var target := find_target()
	if target == null:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		return
	face(target)
	if not is_overclocked and hp <= max_hp * 0.55:
		start_move(_roar)
		return
	var dx := absf(target.global_position.x - global_position.x)
	if _cooldown > 0.0:
		state = State.CHASE
		var near := dx <= close_range * 0.8
		velocity.x = move_toward(velocity.x, 0.0 if near else walk_speed * facing, 600.0 * delta)
		_play(&"guard" if near else &"walk")
		return
	var pick: EnemyMove
	if dx <= close_range:
		pick = _cleave if _last_pick == &"sweep_1" or randf() < 0.25 else _sweep_1
	elif dx <= 230.0:
		pick = _draw_cut if _last_pick != &"draw_cut" else _leap
	else:
		pick = _leap if randf() < 0.55 else _draw_cut
	_last_pick = pick.id
	if pick == _sweep_1:
		_queue = [_sweep_2]
	start_move(pick)


func start_move(move: EnemyMove) -> void:
	super.start_move(move)
	if is_overclocked and move != _roar:
		var fast := EnemyMove.new()
		for p: String in COPIED:
			fast.set(p, move.get(p))
		fast.windup *= 0.78
		fast.cooldown *= 0.6
		fast.damage += 2
		current_move = fast


func _windup_tick(move: EnemyMove, _delta: float) -> void:
	if move.id == &"overclock":
		_flash_color = RED
		GameFeel.shake(1.0, 0.05)


func _move_started(move: EnemyMove) -> void:
	match move.id:
		&"cleave":
			Bolt.fire(get_parent(), global_position + Vector2(facing * 70, 0), Vector2(facing * 250, 0), {
				"ground": true, "size": Vector2(24, 32), "damage": 11, "life": 1.7, "color": RED,
				"knockback": Vector2(160, -220), "launches": true, "source": self, "sfx": &"shock_slam",
			})
		&"leap":
			var target := find_target()
			var dx := target.global_position.x - global_position.x if target else facing * 160.0
			velocity = Vector2(clampf(dx / 0.7, -420.0, 420.0), -340.0)
		&"overclock":
			is_overclocked = true
			walk_speed *= 1.35
			Sfx.play(&"overcharge")
			GameFeel.shake(4.0, 0.4)
			AttackFx.impact(get_parent(), global_position + Vector2(0, -60), RED, 40)
			sprite.self_modulate = Color(1.35, 0.85, 0.8)
			overclocked.emit()


func _active_tick(move: EnemyMove, delta: float) -> void:
	if move.id == &"draw_cut":
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	elif move.id == &"leap" and not is_on_floor():
		velocity.x -= velocity.x * 0.1 * delta
	elif move.id == &"leap" and _state_time > 0.15 and _state_time < move.active:
		_state_time = move.active  # landed: straight into the recovery


## The base slows a move without a lunge to a stop; the leap has to keep flying.
func _run_state(delta: float) -> void:
	var vx := velocity.x
	super._run_state(delta)
	if state == State.ATTACK and current_move and current_move.id == &"leap" and not is_on_floor():
		velocity.x = vx


func stagger(time: float) -> void:
	_queue.clear()
	super.stagger(time)


func move_color(_move: EnemyMove) -> Color:
	return RED


func _die(hit: HitInfo) -> void:
	super._die(hit)
	_queue.clear()


## Beaten, not killed: he goes down and stays down.
func _dead_tick(_delta: float) -> void:
	sprite.modulate.a = 1.0
