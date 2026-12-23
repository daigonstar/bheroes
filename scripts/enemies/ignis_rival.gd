class_name IgnisRival
extends Enemy
## Ignis, fighting Renji in earnest and holding nothing back except the last
## blow. Same school, same height, fists on fire.
##
## Moveset
##   jab         quick, then straight into the haymaker. Parry either
##   haymaker    big swing with a long recovery
##   sweep       low kick. Jump it
##   uppercut    for anyone jumping at him
##   rush        Inferno Rush: crosses the deck and leaves burning tracks
##   ring        Magma Ring: slams the deck, fire runs both ways. Jump it
##   burst       breaks out after four hits in a row, so nobody juggles him
## He knows how Renji fights: land the same attack a third time in a short
## while and he blocks it and answers. Mixing attacks beats him.
##
## He can't be beaten outright. At floor_hp he stops losing health and emits
## had_enough; the fight (ignis_duel.gd) takes it from there.

signal had_enough
## He blocked a move he'd seen too often. first is true only the first time.
signal read_you(first: bool)
signal locked_blades

const FLAME := Color(1.0, 0.45, 0.18)
const REMEMBERS := 6
const COPIED := ["id", "anim", "windup", "active", "recovery", "hitbox", "damage", "knockback", "hitstun",
	"launches", "unblockable", "lunge", "armour", "hitstop", "shake", "cooldown"]

@export var close_range := 62.0
## Health he won't go below, and the health at which the two of them lock.
@export_range(0.0, 1.0, 0.05) var stops_at := 0.3
@export_range(0.0, 1.0, 0.05) var locks_at := 0.65

## Second half of the fight: faster, and the ring comes twice.
var angry := false

## What he does instead of his idle stance while the fight is paused.
var _pose := &""
var _queue: Array[EnemyMove] = []
var _seen: Array[StringName] = []
var _taken := 0
var _last := &""
var _has_read := false
var _done := false
var _locked := false
var _trail := 0.0
var _jab := EnemyMove.make(&"jab", {
	"anim": &"light", "windup": 0.34, "active": 0.14, "recovery": 0.1, "cooldown": 0.0,
	"hitbox": Rect2(0, -62, 56, 34), "damage": 8, "knockback": Vector2(110, -40),
})
var _haymaker := EnemyMove.make(&"haymaker", {
	"anim": &"heavy", "windup": 0.52, "active": 0.18, "recovery": 0.75, "cooldown": 0.8, "armour": true,
	"hitbox": Rect2(2, -72, 70, 56), "damage": 15, "knockback": Vector2(250, -180),
	"launches": true, "hitstop": 0.12, "shake": 4.0,
})
var _answer := EnemyMove.make(&"answer", {
	"anim": &"heavy", "windup": 0.26, "active": 0.18, "recovery": 0.6, "cooldown": 0.6, "armour": true,
	"hitbox": Rect2(2, -72, 66, 56), "damage": 12, "knockback": Vector2(220, -120), "shake": 3.0,
})
var _sweep := EnemyMove.make(&"sweep", {
	"windup": 0.42, "active": 0.18, "recovery": 0.55, "cooldown": 0.8,
	"hitbox": Rect2(-6, -24, 82, 24), "damage": 10, "knockback": Vector2(120, -230), "launches": true,
})
var _uppercut := EnemyMove.make(&"uppercut", {
	"anim": &"special2", "windup": 0.28, "active": 0.24, "recovery": 0.8, "cooldown": 0.9, "armour": true,
	"hitbox": Rect2(-8, -126, 58, 120), "damage": 13, "knockback": Vector2(120, -300),
	"launches": true, "hitstop": 0.1, "shake": 3.0,
})
var _rush := EnemyMove.make(&"rush", {
	"anim": &"special", "windup": 0.62, "active": 0.42, "recovery": 0.85, "cooldown": 1.0, "armour": true,
	"hitbox": Rect2(-10, -66, 62, 60), "damage": 14, "knockback": Vector2(240, -170),
	"launches": true, "lunge": 560.0, "shake": 4.0,
})
var _ring := EnemyMove.make(&"ring", {
	"anim": &"super", "windup": 0.95, "active": 0.4, "recovery": 0.95, "cooldown": 1.2, "armour": true,
	"hitbox": Rect2(-54, -40, 108, 40), "damage": 15, "knockback": Vector2(200, -250),
	"launches": true, "hitstop": 0.12, "shake": 6.0,
})
var _burst := EnemyMove.make(&"burst", {
	"anim": &"super", "windup": 0.22, "active": 0.2, "recovery": 0.5, "cooldown": 0.5, "armour": true,
	"hitbox": Rect2(-60, -84, 120, 84), "damage": 7, "knockback": Vector2(280, -130), "shake": 3.0,
})


func move_color(_move: EnemyMove) -> Color:
	return FLAME


func _physics_process(delta: float) -> void:
	super(delta)
	if _since_hit > 1.4:
		_taken = 0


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
	var to := target.global_position - global_position
	var dx := absf(to.x)
	if to.y < -30.0 and dx < 70.0 and _cooldown < 0.5 and _last != &"uppercut":
		_go(_uppercut)
		return
	if _cooldown > 0.0:
		state = State.CHASE
		var near := dx <= close_range
		velocity.x = move_toward(velocity.x, 0.0 if near else walk_speed * 0.6 * facing, 700.0 * delta)
		_play(&"idle" if near else &"run")
		return
	if dx <= close_range:
		if _last == &"jab":
			_go(_sweep if randf() < 0.6 else _ring)
		else:
			_go(_jab)
			_queue = [_haymaker]
	elif dx <= 260.0 and _last != &"rush" and randf() < 0.05:
		_go(_rush)
	elif dx > 260.0 and randf() < 0.04:
		_go(_ring if _last == &"rush" else _rush)
	else:
		state = State.CHASE
		velocity.x = move_toward(velocity.x, walk_speed * facing, 800.0 * delta)
		_play(&"run")


func _go(move: EnemyMove) -> void:
	_last = move.id
	start_move(move)


func start_move(move: EnemyMove) -> void:
	_taken = 0
	if angry:
		var fast := EnemyMove.new()
		for p: String in COPIED:
			fast.set(p, move.get(p))
		fast.windup *= 0.82
		fast.cooldown *= 0.6
		fast.recovery *= 0.9
		move = fast
	super(move)


func _move_started(move: EnemyMove) -> void:
	_trail = 0.0
	match move.id:
		&"rush":
			Sfx.play_at(&"flame_dash", global_position)
		&"uppercut":
			velocity.y = -210.0
		&"ring":
			_fire_ring(230.0)
			if angry:
				await get_tree().create_timer(0.3, false).timeout
				if is_inside_tree() and not frozen and current_move and current_move.id == &"ring":
					_fire_ring(170.0)
		&"burst":
			AttackFx.impact(get_parent(), global_position + Vector2(0, -40), FLAME, 40.0)


func _fire_ring(speed: float) -> void:
	for dir in [-1, 1]:
		Bolt.fire(get_parent(), global_position + Vector2(dir * 34, 0), Vector2(dir * speed, 0), {
			"ground": true, "size": Vector2(24, 28), "damage": 11, "life": 2.2, "color": FLAME,
			"knockback": Vector2(150, -210), "launches": true, "source": self,
			"sfx": &"shock_slam" if dir == 1 else &"",
		})


func _active_tick(move: EnemyMove, delta: float) -> void:
	if move.id != &"rush":
		return
	velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
	_trail -= delta
	if _trail <= 0.0:
		_trail = 0.09
		Bolt.fire(get_parent(), global_position + Vector2(-facing * 20, 0), Vector2(-facing * 2.0, 0), {
			"ground": true, "size": Vector2(18, 18), "damage": 7, "life": 0.9, "color": FLAME,
			"knockback": Vector2(90, -150), "source": self, "sfx": &"",
		})


# --- Taking hits ----------------------------------------------------------

## Whether he has seen this attack too often lately.
func _reads(id: StringName) -> bool:
	return id != &"" and _seen.count(id) >= 2


static func move_of(hit: HitInfo) -> StringName:
	var who := hit.source as HeroController if is_instance_valid(hit.source) else null
	return who.current_attack.id if who and who.current_attack else &""


func take_hit(hit: HitInfo) -> bool:
	if _done or frozen or state == State.DEAD:
		return false
	var id := move_of(hit)
	if _reads(id) and state in [State.IDLE, State.CHASE, State.HURT, State.RECOVER]:
		_block(hit)
		return true
	if id != &"":
		_seen.append(id)
		if _seen.size() > REMEMBERS:
			_seen.pop_front()
	var floor_hp := roundi(max_hp * stops_at)
	var softened := HitInfo.new()
	for p in ["knockback", "hitstun", "launches", "hitstop", "shake", "facing", "source", "breaks_aegis", "unblockable"]:
		softened.set(p, hit.get(p))
	softened.damage = mini(hit.damage, maxi(hp - floor_hp, 0))
	super(softened)
	hp = maxi(hp, floor_hp)
	if hp <= floor_hp:
		_done = true
		_stop()
		had_enough.emit()
	elif not _locked and hp <= max_hp * locks_at:
		_locked = true
		_stop()
		locked_blades.emit()
	return true


func _on_damaged(_hit: HitInfo) -> void:
	_taken += 1


func _block(hit: HitInfo) -> void:
	_seen.clear()
	face(hit.source)
	velocity.x = hit.knockback.x * 0.2
	Sfx.play_at(&"enemy_block", global_position)
	AttackFx.guard_impact(get_parent(), global_position + Vector2(facing * 14, -36), FLAME, float(hit.damage))
	_queue.clear()
	_last = &"answer"
	start_move(_answer)
	_play(&"block", true)
	read_you.emit(not _has_read)
	_has_read = true


## Play a row for the talking parts, and stay in its last frame. It lasts until
## the next pose or until he is fighting again.
func strike_pose(anim: StringName) -> void:
	_pose = &""
	_play(anim, true)
	_pose = anim


func _play(anim: StringName, restart := false) -> void:
	if frozen and _pose != &"" and anim == &"idle":
		return
	super(anim, restart)


## Fight paused: drop whatever he was doing and stand there.
func _stop() -> void:
	_queue.clear()
	_seen.clear()
	current_move = null
	_pose = &""
	frozen = true
	velocity = Vector2.ZERO
	_enter(State.IDLE)
	_play(&"idle", true)


func _run_state(delta: float) -> void:
	super(delta)
	if state == State.HURT and _taken >= 4 and is_on_floor():
		_queue.clear()
		_last = &"burst"
		start_move(_burst)


func stagger(time: float) -> void:
	_queue.clear()
	super(time)


## His sheet has no launched or knocked-out rows, only a knockdown.
func _resolve(anim: StringName) -> StringName:
	if anim in [&"launched", &"ko"] and not _has_anim(anim):
		return &"knockdown"
	return super(anim)
