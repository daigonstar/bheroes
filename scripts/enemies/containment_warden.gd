class_name ContainmentWarden
extends BossBody
## The Containment Warden, who runs the squads around the Scar and has been
## standing next to it for longer than is good for anyone. The mini-boss of the
## Courier Board's last bounty (scenes/areas/ward3_post.tscn). Poise and
## parries: BossBody.
##
## Moveset
##   baton        two swings. The first passes over a crouch. Parry both
##   rush         shield down, straight at you, red flash. Roll or jump it.
##                WEAK POINT: missing leaves the shield out of the way
##   canisters    slow air where you stand, and one behind you. Move early
##   seal         second half: three canisters at once, then a wave along the floor

const EMERALD := StasisPocket.EMERALD

@export var close_range := 50.0

var _last: StringName = &""

var _baton_1 := EnemyMove.make(&"baton_1", {
	"anim": &"cleave", "windup": 0.44, "active": 0.14, "recovery": 0.14, "cooldown": 0.0,
	"hitbox": Rect2(5, -60, 54, 20), "damage": 10, "knockback": Vector2(120, -40),
})
var _baton_2 := EnemyMove.make(&"baton_2", {
	"anim": &"cleave", "windup": 0.4, "active": 0.18, "recovery": 0.7, "cooldown": 1.0,
	"hitbox": Rect2(4, -76, 52, 62), "damage": 14, "knockback": Vector2(210, -230),
	"launches": true, "hitstop": 0.1, "shake": 3.0,
})
var _rush := EnemyMove.make(&"rush", {
	"anim": &"cleave", "windup": 0.62, "active": 0.42, "recovery": 0.6, "cooldown": 1.1, "armour": true,
	"hitbox": Rect2(3, -68, 34, 66), "damage": 16, "knockback": Vector2(280, -160),
	"lunge": 370.0, "stuck": 1.6, "shake": 3.0, "unblockable": true, "launches": true,
})
var _canisters := EnemyMove.make(&"canisters", {
	"anim": &"anchor_drop", "windup": 0.6, "active": 0.3, "recovery": 0.7, "cooldown": 1.1,
})
var _wave := EnemyMove.make(&"wave", {
	"anim": &"anchor_drop", "windup": 0.8, "active": 0.15, "recovery": 0.9, "cooldown": 1.2, "armour": true,
	"hitbox": Rect2(6, -44, 50, 44), "damage": 14, "knockback": Vector2(170, -240),
	"launches": true, "hitstop": 0.1, "shake": 4.0,
})
var _seal := EnemyMove.make(&"seal", {
	"anim": &"anchor_drop", "windup": 1.0, "active": 0.3, "recovery": 0.4, "cooldown": 0.3, "armour": true,
})


func move_color(move: EnemyMove) -> Color:
	return Color(1, 0.4, 0.3) if move.unblockable else EMERALD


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
	if not turned and hp <= max_hp * turns_at:
		_queue = []
		_second_half(_seal)
		return
	var dx := absf(target.global_position.x - global_position.x)
	if _cooldown > 0.0:
		state = State.CHASE
		var close := dx <= close_range
		velocity.x = move_toward(velocity.x, 0.0 if close else walk_speed * facing, 600.0 * delta)
		_play(&"idle" if close else &"walk")
		return
	var pick := _canisters
	if dx <= close_range + 8.0:
		pick = _baton_1 if _last != &"baton_1" else _wave
	elif turned and _last != &"seal" and randf() < 0.25:
		pick = _seal
	elif dx <= 220.0 and _last != &"rush":
		pick = _rush
	elif _last == &"canisters":
		pick = _rush
	_last = pick.id
	if pick == _baton_1:
		_queue = [_baton_2]
	elif pick == _seal:
		_queue = [_wave]
	start_move(pick)


func _punish_heal() -> EnemyMove:
	return _rush


func _answer_to(habit: StringName) -> EnemyMove:
	match habit:
		BossRead.MASHING: return _baton_2
		BossRead.GUARDING: return _rush
		BossRead.JUMPING: return _baton_2
	return null


func _move_started(move: EnemyMove) -> void:
	match move.id:
		&"canisters":
			_throw([0.0, 110.0 * facing])
		&"seal":
			Sfx.play(&"overcharge")
			_throw([0.0, -120.0, 120.0])
		&"wave":
			for dir: float in ([-1.0, 1.0] if turned else [float(facing)]):
				Bolt.fire(get_parent(), position + Vector2(dir * 30, 0), Vector2(dir * 240, 0), {
					"ground": true, "size": Vector2(24, 30), "damage": 10, "life": 1.8, "color": EMERALD,
					"knockback": Vector2(150, -210), "launches": true, "source": self, "sfx": &"shock_slam" if dir == facing else &"",
				})


func _throw(offsets: Array) -> void:
	var target := find_target()
	if target == null:
		return
	var at := target.global_position.x - global_position.x + position.x
	for dx: float in offsets:
		StasisCanister.lob(get_parent(), position + Vector2(facing * 20, -52), Vector2(at + dx, position.y), 0.8)


func _active_tick(move: EnemyMove, delta: float) -> void:
	if move.id == &"rush":
		velocity.x = move_toward(velocity.x, 0.0, 460.0 * delta)
