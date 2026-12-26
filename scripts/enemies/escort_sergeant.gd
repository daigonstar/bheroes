class_name EscortSergeant
extends BossBody
## The Escort Sergeant: phase 2 of the Archon Escort, the mag-van's
## commander in heavy Aegis armour with a shock baton, fought in the wreck's
## headlights. His Aegis is a front wall that soaks a lot; two heavies (or Flame
## Dashes) break it and drop him into a long stagger. Mashing light hits into
## the wall gets punished with a riposte. Poise and parries: see BossBody.
##
## Moveset
##   baton_1/2/3   three-hit baton string; the third launches
##   shield_bash   armoured lunge behind the Aegis
##   shock_slam    overhead slam, a shockwave runs along the floor (jump it)
##   sidearm       three pulse-pistol shots when the hero keeps away
##   grab          red flash: goes through a guard. Roll or jump
##   riposte       throws the hero off and swings back after three blocked hits in a
##                 row, or too many in a row once the Aegis is down. Duck or parry it
##   overcharge    below 45% HP, once: roars, calls a trooper, gets faster,
##                 and adds arc_sweep (a long electrified dash slash)
##   last stand    below 25%: three shock slams in a row

signal called_reinforcements(at: Vector2)
signal overcharged

@export var close_range := 42.0

var overcharge := false
var _blocked_streak := 0
var _streak_time := 0.0

var _baton_1 := EnemyMove.make(&"baton_1", {
	"windup": 0.4, "active": 0.14, "recovery": 0.12, "cooldown": 0.0,
	"hitbox": Rect2(6, -56, 42, 18), "damage": 9, "knockback": Vector2(120, -40),
})
var _baton_2 := EnemyMove.make(&"baton_2", {
	"windup": 0.22, "active": 0.14, "recovery": 0.12, "cooldown": 0.0,
	"hitbox": Rect2(6, -50, 42, 44), "damage": 9, "knockback": Vector2(130, -40),
})
var _baton_3 := EnemyMove.make(&"baton_3", {
	"windup": 0.38, "active": 0.18, "recovery": 0.7, "cooldown": 1.0,
	"hitbox": Rect2(4, -66, 44, 50), "damage": 14, "knockback": Vector2(220, -260),
	"launches": true, "hitstop": 0.1, "shake": 3.5,
})
var _bash := EnemyMove.make(&"shield_bash", {
	"windup": 0.55, "active": 0.4, "recovery": 0.6, "cooldown": 1.2, "armour": true, "stuck": 1.4,
	"hitbox": Rect2(3, -62, 30, 60), "damage": 12, "knockback": Vector2(280, -120),
	"lunge": 300.0, "shake": 3.0,
})
var _slam := EnemyMove.make(&"shock_slam", {
	"windup": 0.8, "active": 0.15, "recovery": 0.9, "cooldown": 1.4, "armour": true,
	"hitbox": Rect2(6, -38, 46, 38), "damage": 16, "knockback": Vector2(180, -240),
	"launches": true, "hitstop": 0.12, "shake": 5.0,
})
var _sidearm := EnemyMove.make(&"sidearm", {
	"windup": 0.5, "active": 0.55, "recovery": 0.45, "cooldown": 1.6,
})
var _riposte := EnemyMove.make(&"riposte", {
	"windup": 0.12, "active": 0.14, "recovery": 0.5, "cooldown": 0.8, "armour": true,
	"hitbox": Rect2(4, -62, 42, 24), "damage": 12, "knockback": Vector2(240, -140),
	"shake": 3.0,
})
var _sweep := EnemyMove.make(&"arc_sweep", {
	"windup": 0.6, "active": 0.35, "recovery": 0.8, "cooldown": 1.3, "armour": true,
	"hitbox": Rect2(-6, -42, 54, 40), "damage": 15, "knockback": Vector2(260, -200),
	"launches": true, "lunge": 380.0, "shake": 4.0,
})
var _grab := EnemyMove.make(&"grab", {
	"anim": &"shield_bash", "windup": 0.62, "active": 0.3, "recovery": 0.8, "cooldown": 1.0, "armour": true,
	"hitbox": Rect2(3, -60, 30, 58), "damage": 20, "knockback": Vector2(-240, -260),
	"launches": true, "unblockable": true, "lunge": 230.0, "hitstop": 0.14, "shake": 4.0,
})
var _slam_again := EnemyMove.make(&"shock_slam", {
	"windup": 0.42, "active": 0.15, "recovery": 0.16, "cooldown": 0.0, "armour": true,
	"hitbox": Rect2(6, -38, 46, 38), "damage": 14, "knockback": Vector2(180, -240),
	"launches": true, "hitstop": 0.1, "shake": 5.0,
})
var _roar := EnemyMove.make(&"overcharge", {
	"windup": 1.0, "active": 0.3, "recovery": 0.3, "cooldown": 0.4, "armour": true,
})
var _shots_left := 0
var _shot_timer := 0.0
var _last_pick: StringName = &""


func _physics_process(delta: float) -> void:
	_streak_time = maxf(_streak_time - delta, 0.0)
	if _streak_time <= 0.0:
		_blocked_streak = 0
	aegis_raised = weak_left <= 0.0 and (state in [State.IDLE, State.CHASE, State.HURT] or (is_busy() and current_move != null and current_move.id in [&"shield_bash", &"overcharge"]))
	super._physics_process(delta)


func _think(delta: float) -> void:
	if _carry_on():
		return
	var target := find_target()
	if target == null:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		return
	face(target)
	var to := target.global_position - global_position
	var dx := absf(to.x)
	if not overcharge and hp <= max_hp * turns_at:
		_second_half(_roar)
		return
	if _cooldown > 0.0:
		state = State.CHASE
		var sp := walk_speed * (1.3 if overcharge else 1.0)
		velocity.x = move_toward(velocity.x, sp * facing if dx > close_range else 0.0, 600.0 * delta)
		_play(&"walk" if dx > close_range else &"guard")
		return
	var pick: EnemyMove
	if desperate and dx <= 260.0 and _last_pick != &"shock_slam":
		pick = _slam_again
	elif dx <= close_range:
		if _last_pick == &"baton_1":
			pick = _grab if randf() < 0.6 else _slam
		else:
			pick = _baton_1
	elif dx <= 140.0:
		var r := randf()
		if overcharge and r < 0.35:
			pick = _sweep
		elif r < 0.65:
			pick = _bash if _last_pick != &"shield_bash" else _grab
		else:
			pick = _slam
	elif dx <= 320.0:
		pick = _sweep if overcharge and randf() < 0.5 else _sidearm
	else:
		state = State.CHASE
		velocity.x = move_toward(velocity.x, walk_speed * facing, 600.0 * delta)
		_play(&"walk")
		return
	_last_pick = pick.id
	if pick == _baton_1:
		_queue = [_baton_2, _baton_3]
		if overcharge and randf() < 0.5:
			_queue.append(_sweep)
	elif pick == _slam_again:
		_queue = [_slam_again, _slam]
	start_move(pick)


func _punish_heal() -> EnemyMove:
	return _sweep if overcharge else _bash


func _answer_to(habit: StringName) -> EnemyMove:
	match habit:
		BossRead.MASHING: return _riposte
		BossRead.GUARDING: return _grab
		BossRead.JUMPING: return _baton_3
	return null


func _windup_tick(move: EnemyMove, _delta: float) -> void:
	if move.id == &"overcharge":
		_flash_color = Color(0.5, 0.9, 1.0)
		GameFeel.shake(1.0, 0.05)


func _move_started(move: EnemyMove) -> void:
	match move.id:
		&"shock_slam":
			Bolt.fire(get_parent(), global_position + Vector2(facing * 26, 0), Vector2(facing * 240, 0), {
				"ground": true, "size": Vector2(24, 30), "damage": 12, "life": 1.6,
				"color": Color(0.45, 0.9, 1.0), "knockback": Vector2(160, -220), "launches": true,
				"source": self, "sfx": &"shock_slam",
			})
			AttackFx.impact(get_parent(), global_position + Vector2(facing * 26, -4), Color(0.5, 0.9, 1), 30)
		&"sidearm":
			_shots_left = 3
			_shot_timer = 0.0
		&"overcharge":
			overcharge = true
			pace = 0.75
			extra_damage = 3
			Sfx.play(&"overcharge")
			aegis_hp = aegis_max
			walk_speed *= 1.2
			GameFeel.shake(4.0, 0.4)
			AttackFx.impact(get_parent(), global_position + Vector2(0, -44), Color(0.5, 0.9, 1), 40)
			tint = Color(0.75, 0.95, 1.3)
			sprite.self_modulate = tint
			overcharged.emit()
			called_reinforcements.emit(global_position)


func _active_tick(move: EnemyMove, delta: float) -> void:
	if move.id == &"sidearm" and _shots_left > 0:
		_shot_timer -= delta
		if _shot_timer <= 0.0:
			_shot_timer = 0.17
			_shots_left -= 1
			var muzzle := global_position + Vector2(facing * 22, -43)
			var t := find_target()
			var aim := Vector2(facing, 0)
			if t:
				aim = (t.global_position + Vector2(0, -30) - muzzle).normalized()
				if signf(aim.x) != facing:
					aim = Vector2(facing, 0)
			Bolt.fire(get_parent(), muzzle, aim * 250.0, {"damage": 7, "source": self, "color": Color(1, 0.45, 0.4)})
	elif move.lunge != 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)


func take_hit(hit: HitInfo) -> bool:
	var had_aegis := aegis_up() and hit_from_front(hit) and not hit.breaks_aegis
	var result := super.take_hit(hit)
	if had_aegis and aegis_up():
		_blocked_streak += 1
		_streak_time = 1.2
		if _blocked_streak >= 3 and not is_busy():
			_blocked_streak = 0
			reads.fooled += 1
			_turn_aside(hit)
	return result
