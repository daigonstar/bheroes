class_name ArchCantor
extends Enemy
## The Arch-Cantor, warden of the Loom shrine. The face is all mirror: whoever
## was under it was given away first. The fight (choir_trap.gd) decides when the
## Refrain is sung; the rest is here.
##
## Moveset
##   toll      two sweeps of the great fork, the second one lifts you
##   procession  a long glide with the fork level. Jump it or parry it
##   shards    three slivers of mirror, low, middle, low
##   sink      under the water and up again behind you, with a rising strike
##   refrain   at the altar: a chant that ends in a pulse across the whole hall

signal had_enough
signal sank

const SIPHON := Color(0.74, 0.5, 1.0)
const NEVER_BELOW := 0.3

## At the altar nothing reaches the Cantor. The fight sets and clears it.
var singing := false
## The shrine is broken: no more shards, no more sinking, no lower limit.
var alone := false
var enraged := false

var _queue: Array[EnemyMove] = []
var _last: StringName = &""
var _shots := 0
var _shot_clock := 0.0
var _gone := 0.0  # 0 standing, 1 under the water
var _sinking := false
var _come_up := 0.0
var _said_enough := false

var _toll_1 := EnemyMove.make(&"toll_1", {
	"windup": 0.5, "active": 0.14, "recovery": 0.16, "cooldown": 0.0,
	"hitbox": Rect2(8, -84, 82, 54), "damage": 11, "knockback": Vector2(110, -40),
})
var _toll_2 := EnemyMove.make(&"toll_2", {
	"windup": 0.42, "active": 0.16, "recovery": 0.8, "cooldown": 1.0,
	"hitbox": Rect2(8, -104, 88, 100), "damage": 15, "knockback": Vector2(190, -240), "launches": true,
	"hitstop": 0.1, "shake": 3.0,
})
var _procession := EnemyMove.make(&"procession", {
	"windup": 0.65, "active": 0.6, "recovery": 0.75, "cooldown": 1.1, "armour": true, "lunge": 360.0,
	"hitbox": Rect2(10, -56, 86, 28), "damage": 14, "knockback": Vector2(260, -120), "ember_drain": 15.0, "shake": 3.0,
})
var _shards := EnemyMove.make(&"shards", {"windup": 0.6, "active": 0.75, "recovery": 0.5, "cooldown": 1.3})
var _sink := EnemyMove.make(&"sink", {"windup": 0.45, "active": 1.05, "recovery": 0.1, "cooldown": 0.0, "armour": true})
var _rise := EnemyMove.make(&"rise", {
	"windup": 0.32, "active": 0.18, "recovery": 0.85, "cooldown": 1.0,
	"hitbox": Rect2(-46, -118, 92, 118), "damage": 14, "knockback": Vector2(120, -280), "launches": true, "shake": 3.0,
})


func move_color(_move: EnemyMove) -> Color:
	return SIPHON


func _physics_process(delta: float) -> void:
	super(delta)
	_gone = move_toward(_gone, 1.0 if _sinking else 0.0, delta * 3.5)
	visual.scale.y = maxf(1.0 - _gone, 0.04)
	visual.modulate.a = 1.0 if _gone < 0.96 else 0.0


func _think(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	if singing:
		_play(&"refrain")
		return
	if not _queue.is_empty():
		start_move(_queue.pop_front())
		return
	var target := find_target()
	if target == null:
		_play(&"idle")
		return
	face(target)
	state = State.CHASE
	var dx := absf(target.global_position.x - global_position.x)
	if _cooldown > 0.0:
		var near := dx < 74.0
		velocity.x = move_toward(velocity.x, 0.0 if near else walk_speed * facing, 600.0 * delta)
		_play(&"idle" if near else &"walk")
		return
	var pick: EnemyMove
	if dx < 84.0:
		pick = _toll_1 if _last != &"toll_1" or alone else _sink
	elif dx < 260.0:
		pick = _procession if _last != &"procession" else (_toll_1 if alone else _shards)
	elif alone:
		pick = _procession
	else:
		pick = _shards if _last != &"shards" else _sink
	_last = pick.id
	if pick == _toll_1:
		_queue = [_toll_2]
	start_move(pick)


func start_move(move: EnemyMove) -> void:
	super(move)
	if enraged and not alone:
		_state_time = move.windup * 0.2  # everything comes a little sooner


func _move_started(move: EnemyMove) -> void:
	match move:
		_shards:
			_shots = 5 if enraged else 3
			_shot_clock = 0.0
		_sink:
			_sinking = true
			_come_up = 0.0
			Sfx.play_at(&"dodge", global_position)
			GameFeel.spark(get_parent(), global_position, SIPHON, 20)
			sank.emit()


func _active_tick(move: EnemyMove, delta: float) -> void:
	if move == _shards and _shots > 0:
		_shot_clock -= delta
		if _shot_clock <= 0.0:
			_shot_clock = 0.22 if not enraged else 0.14
			var low := _shots % 2 == 1
			_shots -= 1
			Bolt.fire(get_parent(), global_position + Vector2(facing * 40, -14 if low else -62), Vector2(facing * 270, 0), {
				"size": Vector2(18, 6), "damage": 8, "color": Color(0.88, 0.84, 1.0), "ember_drain": 6.0,
				"knockback": Vector2(110, -60), "source": self, "life": 3.5,
			})
	elif move == _procession:
		velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
	elif move == _sink:
		_come_up += delta
		var target := find_target()
		if target and _come_up < 0.75:  # the ring on the water follows, then stops
			global_position.x = move_toward(global_position.x, target.global_position.x, 420.0 * delta)


func _move_ended(move: EnemyMove) -> void:
	if move == _sink:
		_sinking = false
		_queue = [_rise]


func under_water() -> bool:
	return _gone > 0.5


## Up to the altar, out of reach, until the fight says otherwise.
func sing_at(x: float) -> void:
	_queue.clear()
	current_move = null
	_sinking = false
	singing = true
	global_position.x = x
	_gone = 1.0
	velocity = Vector2.ZERO
	_enter(State.IDLE)


func stop_singing(stunned: float) -> void:
	singing = false
	_gone = 0.0  # up at once, even if the bell was struck as the chant began
	if stunned > 0.0:
		stagger(stunned)
	else:
		_cooldown = 0.8


func take_hit(hit: HitInfo) -> bool:
	if under_water():
		return false
	if singing:
		AttackFx.guard_impact(get_parent(), global_position + Vector2(-hit.facing * 20, -50), SIPHON, float(hit.damage))
		Sfx.play_at(&"enemy_block", global_position)
		return true
	var floor_hp := 0 if alone else ceili(max_hp * NEVER_BELOW)
	if not alone and hp - hit.damage * 2 <= floor_hp:
		# One more like that would end it too early: the shrine holds the Cantor up.
		hit.damage = clampi(hp - floor_hp, 0, hit.damage)
		if hp <= floor_hp or hit.damage == 0:
			_enough()
			return true
	var landed := super(hit)
	if not alone and hp <= floor_hp:
		hp = maxi(hp, floor_hp)
		_enough()
	return landed


func _enough() -> void:
	if not _said_enough:
		_said_enough = true
		had_enough.emit()


func stagger(time: float) -> void:
	if singing or under_water():
		return
	_queue.clear()
	super(time)


## Broken, not killed: the Cantor kneels where it ends.
func _dead_tick(_delta: float) -> void:
	sprite.modulate.a = 1.0


func _draw() -> void:
	super()
	if _gone > 0.9 and _sinking:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.2))
		for k in 3:
			draw_arc(Vector2.ZERO, 14.0 + k * 14.0 + 4.0 * sin(_come_up * 14.0), 0.0, TAU, 28, Color(SIPHON, 0.9 - k * 0.25), 3.0)
		draw_set_transform(Vector2.ZERO)
	if singing:
		var t := Time.get_ticks_msec() / 1000.0
		draw_arc(Vector2(0, -56), 62.0 + 3.0 * sin(t * 5.0), 0.0, TAU, 40, Color(SIPHON, 0.55), 2.0)
