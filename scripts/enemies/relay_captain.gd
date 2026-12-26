class_name RelayCaptain
extends BossBody
## The Red Circuit captain holding the Ward-7 relay, with an odachi longer
## than he is. Slow, huge arcs; the danger is standing where the blade ends.
## Get inside the swing or jump it, then punish the recovery. Poise and
## parries: see BossBody.
##
## Moveset
##   sweep_1/2    two wide level cuts, the second turned back the other way
##   cleave       overhead chop: a shockwave runs along the roof (jump it).
##                WEAK POINT: if it hits nobody the blade is stuck in the roof
##   draw_cut     sheathes, then crosses half the arena in one slash
##   leap         jumps at you and lands blade first when you keep away
##   pommel       red flash: the hilt, straight through a guard. Roll it
##   overclock    at half health, once: burns stolen reflex ware, faster from then on,
##                and draw_cut comes two or three times in a row
##   blossom      his second half: he crosses the whole roof three times and leaves
##                a red line each time. Low, high, low: jump, crouch, jump.
##                He ends it next to the hero, open
##   petals       last stand, below 25%: he sheathes the blade and cuts the whole
##                roof along the red lines. Stand between them or roll through

signal overclocked

const RED := Color(1.0, 0.36, 0.3)

@export var close_range := 58.0
## The arena's left and right end, for the move that crosses it (the fight sets it).
@export var arena := Vector2.ZERO

## Rows his sheet doesn't have yet, and what plays until it does.
const STAND_INS := {
	&"cleave_stuck": &"cleave", &"cleave_free": &"guard", &"pommel": &"sweep_1", &"sheathed": &"guard",
	&"blossom_dash": &"draw_cut", &"blossom_end": &"guard",
}
const CROSSINGS := 3
const CROSS_EVERY := 0.6

var is_overclocked := false
var _last_pick: StringName = &""
var _sweep_1 := EnemyMove.make(&"sweep_1", {
	"windup": 0.52, "active": 0.16, "recovery": 0.16, "cooldown": 0.0,
	"hitbox": Rect2(0, -56, 68, 18), "damage": 11, "knockback": Vector2(170, -70),
})
var _sweep_2 := EnemyMove.make(&"sweep_2", {
	"windup": 0.36, "active": 0.16, "recovery": 0.8, "cooldown": 1.0,
	"hitbox": Rect2(-20, -34, 88, 30), "damage": 12, "knockback": Vector2(230, -110), "shake": 3.0,
})
var _cleave := EnemyMove.make(&"cleave", {
	"windup": 0.85, "active": 0.16, "recovery": 1.0, "cooldown": 1.1, "armour": true,
	"hitbox": Rect2(6, -72, 60, 72), "damage": 17, "knockback": Vector2(180, -250),
	"launches": true, "hitstop": 0.12, "shake": 5.0, "stuck": 1.7,
})
var _draw_cut := EnemyMove.make(&"draw_cut", {
	"windup": 0.75, "active": 0.42, "recovery": 0.95, "cooldown": 1.2, "armour": true,
	"hitbox": Rect2(-12, -46, 66, 38), "damage": 15, "knockback": Vector2(260, -160),
	"launches": true, "lunge": 620.0, "shake": 4.0,
})
var _leap := EnemyMove.make(&"leap", {
	"windup": 0.45, "active": 0.75, "recovery": 0.7, "cooldown": 1.0, "armour": true,
	"hitbox": Rect2(-16, -38, 52, 42), "damage": 13, "knockback": Vector2(200, -170), "shake": 3.5,
})
var _draw_again := EnemyMove.make(&"draw_cut", {
	"windup": 0.44, "active": 0.42, "recovery": 0.2, "cooldown": 0.0, "armour": true,
	"hitbox": Rect2(-12, -46, 66, 38), "damage": 14, "knockback": Vector2(260, -160),
	"launches": true, "lunge": 620.0, "shake": 4.0,
})
var _pommel := EnemyMove.make(&"pommel", {
	"anim": &"pommel", "windup": 0.6, "active": 0.2, "recovery": 0.75, "cooldown": 0.8, "armour": true,
	"hitbox": Rect2(0, -56, 42, 42), "damage": 19, "knockback": Vector2(300, -200),
	"launches": true, "unblockable": true, "lunge": 260.0, "hitstop": 0.14, "shake": 4.0,
})
var _petals := EnemyMove.make(&"petals", {
	"anim": &"sheathed", "windup": 0.9, "active": 1.7, "recovery": 1.1, "cooldown": 0.8, "armour": true,
})
var _blossom := EnemyMove.make(&"blossom", {
	"anim": &"sheathed", "windup": 0.7, "active": CROSS_EVERY * CROSSINGS, "recovery": 1.5, "cooldown": 0.8, "armour": true,
})
var _crossing := -1
var _from_x := 0.0
var _to_x := 0.0
var _petal_clock := 0.0
var _petal_rounds := 0
var _roar := EnemyMove.make(&"overclock", {
	"windup": 1.0, "active": 0.3, "recovery": 0.3, "cooldown": 0.4, "armour": true,
})


func _think(delta: float) -> void:
	if _carry_on():
		return
	var target := find_target()
	if target == null:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		return
	face(target)
	if not is_overclocked and hp <= max_hp * turns_at:
		_second_half(_roar)
		_queue = [_blossom]
		return
	var dx := absf(target.global_position.x - global_position.x)
	if _cooldown > 0.0:
		state = State.CHASE
		var near := dx <= close_range * 0.8
		velocity.x = move_toward(velocity.x, 0.0 if near else walk_speed * facing, 600.0 * delta)
		_play(&"guard" if near else &"walk")
		return
	var pick: EnemyMove
	if desperate and _last_pick != &"petals" and randf() < 0.45:
		pick = _petals
	elif is_overclocked and arena != Vector2.ZERO and _last_pick != &"blossom" and randf() < 0.18:
		pick = _blossom
	elif dx <= close_range:
		if _last_pick == &"sweep_1":
			pick = _pommel if randf() < 0.4 else _cleave
		else:
			pick = _sweep_1
	elif dx <= 230.0:
		pick = _draw_cut if _last_pick != &"draw_cut" else _leap
	else:
		pick = _leap if randf() < 0.55 else _draw_cut
	_last_pick = pick.id
	if pick == _sweep_1:
		_queue = [_sweep_2]
		if is_overclocked:
			_queue.append(_cleave if randf() < 0.5 else _draw_cut)
	elif pick == _draw_cut and is_overclocked:
		pick = _draw_again
		_queue = [_draw_cut]
		if randf() < 0.5:
			_queue.push_front(_draw_again)
	start_move(pick)


func _punish_heal() -> EnemyMove:
	return _draw_cut


func _answer_to(habit: StringName) -> EnemyMove:
	match habit:
		BossRead.MASHING: return _sweep_2
		BossRead.GUARDING: return _pommel
		BossRead.JUMPING: return _cleave
	return null


func _windup_tick(move: EnemyMove, _delta: float) -> void:
	if move.id == &"overclock":
		_flash_color = RED
		GameFeel.shake(1.0, 0.05)


func _move_started(move: EnemyMove) -> void:
	match move.id:
		&"cleave":
			Bolt.fire(get_parent(), global_position + Vector2(facing * 46, 0), Vector2(facing * 250, 0), {
				"ground": true, "size": Vector2(24, 32), "damage": 11, "life": 1.7, "color": RED,
				"knockback": Vector2(160, -220), "launches": true, "source": self, "sfx": &"shock_slam",
			})
		&"leap":
			var target := find_target()
			var dx := target.global_position.x - global_position.x if target else facing * 160.0
			velocity = Vector2(clampf(dx / 0.7, -420.0, 420.0), -340.0)
		&"blossom":
			_crossing = -1
		&"petals":
			_petal_clock = 0.0
			_petal_rounds = 3
		&"overclock":
			burn_reflexes()
			Sfx.play(&"overcharge")
			GameFeel.shake(4.0, 0.4)
			AttackFx.impact(get_parent(), global_position + Vector2(0, -40), RED, 40)
			overclocked.emit()


## Faster and harder from here on.
func burn_reflexes() -> void:
	is_overclocked = true
	pace = 0.78
	extra_damage = 3
	walk_speed *= 1.35
	sprite.self_modulate = Color(1.35, 0.85, 0.8)


func _active_tick(move: EnemyMove, delta: float) -> void:
	if move.id == &"draw_cut":
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	elif move.id == &"blossom":
		_cross(delta)
	elif move.id == &"petals":
		_petal_clock -= delta
		if _petal_clock <= 0.0 and _petal_rounds > 0:
			_petal_clock = 0.6
			_petal_rounds -= 1
			_cut_the_roof()
	elif move.id == &"leap" and not is_on_floor():
		velocity.x -= velocity.x * 0.1 * delta
	elif move.id == &"leap" and _state_time > 0.15 and _state_time < move.active:
		_state_time = move.active  # landed: straight into the recovery


## One end of the roof to the other, faster than he can be followed. The line he
## leaves lands a little after he has gone by.
func _cross(_delta: float) -> void:
	var now := mini(int(_state_time / CROSS_EVERY), CROSSINGS - 1)
	if now != _crossing:
		_crossing = now
		_from_x = global_position.x
		_to_x = arena.x + 50.0 if _from_x > (arena.x + arena.y) / 2.0 else arena.y - 50.0
		var target := find_target()
		if now == CROSSINGS - 1 and target:  # the last one stops where he can be hit back
			_to_x = clampf(target.global_position.x + signf(_to_x - _from_x) * 64.0, arena.x + 50.0, arena.y - 50.0)
		facing = 1 if _to_x > _from_x else -1
		_play(&"blossom_dash", true)
		Sfx.play_at(&"swing_heavy", global_position)
		StrikeLine.warn(get_parent(), Vector2(arena.x, _floor() - (48.0 if now % 2 else 12.0)), Vector2.RIGHT, arena.y - arena.x,
			{"wait": 1.0, "damage": 14, "bite": bite, "color": RED, "source": self})
	global_position.x = lerpf(_from_x, _to_x, clampf((_state_time - _crossing * CROSS_EVERY) / 0.26, 0.0, 1.0))


func _move_ended(move: EnemyMove) -> void:
	if move.id == &"blossom":
		if find_target():
			face(find_target())
		_play(&"blossom_end", true)


func _get_stuck(move: EnemyMove) -> void:
	super(move)
	_play(&"cleave_stuck", true)
	GameFeel.spark(get_parent(), position + Vector2(facing * 46, -4), Color(0.8, 0.75, 0.7), 14)


func _physics_process(delta: float) -> void:
	super(delta)
	if state == State.RECOVER and sprite.animation == &"cleave_stuck" and weak_left <= 0.25:
		_play(&"cleave_free", true)


func _resolve(anim: StringName) -> StringName:
	if STAND_INS.has(anim) and not _has_anim(anim):
		return STAND_INS[anim]
	return super(anim)


## Slanting cuts across the roof: one through the hero, one to each side.
func _cut_the_roof() -> void:
	var target := find_target()
	if target == null:
		return
	var lean := 0.5 if _petal_rounds % 2 == 0 else -0.5
	for side: float in [-1.0, 0.0, 1.0]:
		var foot := Vector2(target.global_position.x + side * 170.0, _floor())
		var way := Vector2(lean, 1.0).normalized()
		StrikeLine.warn(get_parent(), foot - way * 300.0, way, 300.0,
			{"wait": 0.85, "damage": 15, "bite": bite, "color": RED, "source": self})


func _floor() -> float:
	return global_position.y - 2.0


## The base slows a move without a lunge to a stop; the leap has to keep flying.
func _run_state(delta: float) -> void:
	var vx := velocity.x
	super._run_state(delta)
	if state == State.ATTACK and current_move and current_move.id == &"leap" and not is_on_floor():
		velocity.x = vx


func move_color(_move: EnemyMove) -> Color:
	return RED
