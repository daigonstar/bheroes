class_name Dredger
extends BossBody
## The Dredger, the machine Archon sent to clear the sump under Cinder Ward (an
## optional boss, scenes/areas/cinder_heights.tscn). Poise and parries: BossBody.
##
## Moveset
##   haymaker    a piston punch, then a second one. Parry both
##   charge      head down across the sump when you keep away. Jump or roll it.
##               WEAK POINT: into a wall, and it has to pull itself out
##   slam        shockwaves both ways. Jump them
##   grab        red flash: goes through a guard. Roll it
##   geysers     its second half: oil bursts out of the floor, further out each time.
##               Stand between two of them
##   last stand  below 30%: three slams in a row, and the roof starts coming down

const OIL := Color(1.0, 0.6, 0.2)

@export var close_range := 60.0

var _last: StringName = &""
var _bursts := 0
var _geysers := EnemyMove.make(&"geysers", {
	"anim": &"slam", "windup": 0.9, "active": 1.3, "recovery": 0.9, "cooldown": 0.9, "armour": true,
})
var _haymaker := EnemyMove.make(&"haymaker", {
	"windup": 0.5, "active": 0.18, "recovery": 0.14, "cooldown": 0.0, "armour": true,
	"hitbox": Rect2(8, -84, 58, 46), "damage": 11, "knockback": Vector2(150, -60), "shake": 3.0,
})
var _haymaker_2 := EnemyMove.make(&"haymaker", {
	"windup": 0.42, "active": 0.18, "recovery": 0.7, "cooldown": 0.9, "armour": true, "lunge": 120.0,
	"hitbox": Rect2(8, -84, 58, 58), "damage": 15, "knockback": Vector2(260, -170),
	"launches": true, "hitstop": 0.1, "shake": 3.5,
})
var _charge := EnemyMove.make(&"charge", {
	"anim": &"charge", "windup": 0.7, "active": 0.7, "recovery": 0.9, "cooldown": 1.0, "armour": true, "lunge": 430.0,
	"hitbox": Rect2(0, -84, 52, 80), "damage": 16, "knockback": Vector2(280, -200), "launches": true, "shake": 4.0,
})
var _slam := EnemyMove.make(&"slam", {
	"windup": 0.75, "active": 0.15, "recovery": 0.85, "cooldown": 1.1, "armour": true,
	"hitbox": Rect2(-10, -40, 74, 40), "damage": 14, "knockback": Vector2(160, -220),
	"launches": true, "hitstop": 0.1, "shake": 5.0,
})
var _slam_again := EnemyMove.make(&"slam", {
	"windup": 0.45, "active": 0.15, "recovery": 0.15, "cooldown": 0.0, "armour": true,
	"hitbox": Rect2(-10, -40, 74, 40), "damage": 12, "knockback": Vector2(160, -220),
	"launches": true, "hitstop": 0.1, "shake": 5.0,
})
var _grab := EnemyMove.make(&"grab", {
	"windup": 0.6, "active": 0.25, "recovery": 0.75, "cooldown": 1.0, "armour": true,
	"hitbox": Rect2(4, -74, 44, 60), "damage": 18, "knockback": Vector2(-220, -280),
	"launches": true, "unblockable": true, "lunge": 210.0, "hitstop": 0.14, "shake": 4.0,
})


func move_color(move: EnemyMove) -> Color:
	return Color(1, 0.4, 0.3) if move.unblockable else OIL


func _think(delta: float) -> void:
	var target := find_target()
	if target == null or absf(target.global_position.x - global_position.x) > sight_range \
			or absf(target.global_position.y - global_position.y) > 160.0:
		state = State.IDLE
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		return
	if _carry_on():
		return
	face(target)
	var dx := absf(target.global_position.x - global_position.x)
	if _cooldown > 0.0:
		state = State.CHASE
		velocity.x = move_toward(velocity.x, walk_speed * facing if dx > close_range else 0.0, 600.0 * delta)
		_play(&"walk" if dx > close_range else &"idle")
		return
	if not turned and hp <= max_hp * turns_at:
		_second_half(_geysers)
		return
	var pick := _charge
	if desperate and _last != &"slam":
		pick = _slam_again
	elif turned and _last != &"geysers" and randf() < 0.3:
		pick = _geysers
	elif dx <= close_range:
		pick = _haymaker if _last != &"haymaker" else (_grab if randf() < 0.6 else _slam)
	elif dx <= 200.0:
		pick = _slam if _last != &"slam" else _grab
	elif _last == &"charge":
		pick = _slam
	_last = pick.id
	if pick == _haymaker:
		_queue = [_haymaker_2]
	elif pick == _slam_again:
		_queue = [_slam_again, _slam]
	start_move(pick)


func _punish_heal() -> EnemyMove:
	return _charge


func _answer_to(habit: StringName) -> EnemyMove:
	match habit:
		BossRead.MASHING: return _haymaker_2
		BossRead.GUARDING: return _grab
		BossRead.JUMPING: return _haymaker_2
	return null


func _move_started(move: EnemyMove) -> void:
	if move.id == &"geysers":
		_bursts = 0
	if move.id != &"slam":
		return
	for dir in [-1, 1]:
		Bolt.fire(get_parent(), global_position + Vector2(dir * 30, 0), Vector2(dir * 230, 0), {
			"ground": true, "size": Vector2(22, 26), "damage": 10, "life": 2.0, "color": OIL,
			"knockback": Vector2(140, -200), "launches": true, "source": self, "sfx": &"shock_slam" if dir == 1 else &"",
		})
	AttackFx.impact(get_parent(), position + Vector2(facing * 30, -4), OIL, 30)
	if desperate and find_target():
		var at: Vector2 = find_target().global_position - global_position + position
		StrikeLine.warn(get_parent(), Vector2(at.x, position.y - 220.0), Vector2.DOWN, 218.0,
			{"wait": 0.9, "damage": 12, "bite": bite, "color": OIL, "source": self})


func _active_tick(move: EnemyMove, delta: float) -> void:
	if move.id == &"grab":
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
	elif move.id == &"charge" and is_on_wall():
		_state_time = move.active
		move.recovery = maxf(move.recovery, 2.0)
		expose(2.0)
		Sfx.play_at(&"van_impact", global_position)
		GameFeel.shake(5.0, 0.3)
	elif move.id == &"geysers" and _bursts < 6 and _state_time >= _bursts * 0.2:
		_bursts += 1
		for dir: float in [-1.0, 1.0]:
			StrikeLine.warn(get_parent(), position + Vector2(dir * (10.0 + _bursts * 64.0), -2), Vector2.UP, 130.0,
				{"wait": 0.7, "damage": 12, "bite": bite, "color": OIL, "source": self})
