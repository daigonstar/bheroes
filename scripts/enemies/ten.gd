class_name Ten
extends BossBody
## Unit Ten, who replaced Volt at the works under the City Centre (Volt's side
## mission, "Good Morning, Nine"). She has Volt's face, Volt's moves and a
## limiter that is still switched on.
##
##   string      two strikes and a kick
##   burst       a short, heavy discharge right in front of her
##   beam        lines you up at chest height, and fires 0.4 seconds later
##   pulse       red flash: a ring all round her. Guarding doesn't help
##   the list    rises out of reach and approves you, again and again: each line
##               falls where you'll be in 0.4 seconds if you carry on, so turn
##               round. She comes down tired
##   a question  from half health on she stops in the middle of things and asks
##               one. The limiter corrects her. That is the opening

## She has stopped to ask something (0, 1, 2 ...).
signal asked(which: int)
signal halfway
## Out of health. She isn't destroyed: TenFight takes over.
signal stopped

const RED := Color(1.0, 0.3, 0.36)
const PALE := Color(0.75, 0.92, 1.0)
## How long the works gives to each name.
const APPROVED_IN := 0.4

## Names on the list each time she rises, and seconds between two of them.
@export var names := 4
@export var name_every := 0.62
## How high she floats to read it.
@export var reading_height := 104.0
## From half health: every so many moves she asks something instead.
@export var ask_every := 3
@export var arena := Vector2(0, 1000)

## True once the fight has stopped halfway (TenFight).
var questioning := false

var _last: StringName = &""
var _moves := 0
var _questions := 0
var _left := 0
var _clock := 0.0
var _floor_y := 0.0
var _was_braced := 0.5

var _strike := EnemyMove.make(&"strike", {
	"anim": &"light1", "windup": 0.42, "active": 0.12, "recovery": 0.08, "cooldown": 0.0, "lunge": 110.0,
	"hitbox": Rect2(4, -62, 52, 24), "damage": 9, "knockback": Vector2(110, -40),
})
var _cross := EnemyMove.make(&"cross", {
	"anim": &"light2", "windup": 0.3, "active": 0.12, "recovery": 0.08, "cooldown": 0.0, "lunge": 110.0,
	"hitbox": Rect2(4, -66, 56, 44), "damage": 9, "knockback": Vector2(110, -40),
})
var _kick := EnemyMove.make(&"kick", {
	"anim": &"light3", "windup": 0.4, "active": 0.16, "recovery": 0.7, "cooldown": 0.7, "lunge": 130.0,
	"hitbox": Rect2(2, -78, 70, 62), "damage": 14, "knockback": Vector2(260, -190), "launches": true, "shake": 3.5,
})
var _burst := EnemyMove.make(&"burst", {
	"anim": &"heavy", "windup": 0.7, "active": 0.2, "recovery": 0.75, "cooldown": 0.8, "armour": true,
	"hitbox": Rect2(8, -76, 86, 62), "damage": 17, "knockback": Vector2(300, -160), "launches": true, "shake": 4.5,
})
var _beam := EnemyMove.make(&"beam", {
	"anim": &"plasma_beam", "windup": 0.5, "active": 0.55, "recovery": 0.5, "cooldown": 0.7,
})
var _pulse := EnemyMove.make(&"pulse", {
	"anim": &"emp_pulse", "windup": 0.85, "active": 0.16, "recovery": 0.9, "cooldown": 0.9, "armour": true, "unblockable": true,
	"hitbox": Rect2(-92, -84, 184, 84), "damage": 15, "knockback": Vector2(240, -220), "launches": true, "shake": 5.0,
})
var _the_list := EnemyMove.make(&"the_list", {
	"anim": &"hover", "windup": 0.7, "active": 9.0, "recovery": 1.25, "cooldown": 0.6, "armour": true,
})
var _question := EnemyMove.make(&"question", {
	"anim": &"interact", "windup": 0.05, "active": 1.7, "recovery": 0.35, "cooldown": 0.3,
})


func _ready() -> void:
	super()
	_floor_y = position.y
	_was_braced = braced


func move_color(_move: EnemyMove) -> Color:
	return RED


func _think(delta: float) -> void:
	braced = _was_braced
	if _carry_on():
		return
	var target := find_target()
	if target == null:
		_drift(0.0, delta)
		return
	face(target)
	var gap := absf(target.global_position.x - global_position.x)
	if _cooldown > 0.0:
		_drift(0.0 if gap < 60.0 else walk_speed, delta)
		return
	_moves += 1
	if questioning and _moves % ask_every == 0:
		_begin(_question)
		return
	var pick := _strike
	if gap > 190.0:
		pick = _beam if _last == &"the_list" or randf() < 0.45 else _the_list
	elif gap > 84.0:
		pick = [_strike, _beam, _the_list].pick_random()
	else:
		pick = [_strike, _strike, _burst, _pulse].pick_random()
	if pick.id == _last:
		pick = _strike if pick != _strike else _burst
	if pick == _strike:
		_queue.assign([_cross, _kick] if gap < 130.0 else [_kick])
	_begin(pick)


## She floats. She never walks.
func _drift(speed: float, delta: float) -> void:
	state = State.CHASE
	velocity.x = move_toward(velocity.x, speed * facing, 500.0 * delta)
	_play(&"run" if speed > 0.0 else &"idle")


func _begin(move: EnemyMove) -> void:
	_last = move.id
	start_move(move)


func _punish_heal() -> EnemyMove:
	return _beam


func _answer_to(habit: StringName) -> EnemyMove:
	match habit:
		BossRead.MASHING: return _kick
		BossRead.GUARDING: return _pulse
		BossRead.JUMPING: return _kick
	return null


func _windup_tick(move: EnemyMove, delta: float) -> void:
	if move.id == &"the_list":
		_float_to(reading_height, delta)


func _move_started(move: EnemyMove) -> void:
	match move.id:
		&"beam":
			for h: float in ([44.0] if not desperate else [44.0, 14.0]):
				StrikeLine.warn(get_parent(), position + Vector2(facing * 22, -h), Vector2(facing, 0), 760.0,
					{"wait": APPROVED_IN + (0.0 if h > 20.0 else 0.35), "damage": 12, "bite": bite, "color": RED, "source": self})
			Sfx.play_at(&"ui_move", global_position)
		&"pulse":
			AttackFx.impact(get_parent(), position + Vector2(0, -40), RED, 92.0)
			Sfx.play_at(&"overcharge", global_position)
		&"the_list":
			_left = names + (2 if desperate else 0)
			_clock = 0.0
		&"question":
			braced = 1.0
			sprite.self_modulate = Color(0.8, 0.86, 1.0)
			GameFeel.spark(get_parent(), position + Vector2(facing * 6, -66), PALE, 8)
			expose(move.active)
			asked.emit(_questions)
			_questions += 1


func _active_tick(move: EnemyMove, delta: float) -> void:
	if move.id == &"question":
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		if _state_time > 1.45:  # the limiter
			sprite.self_modulate = Color(1.0, 0.45, 0.45)
			if Engine.get_physics_frames() % 5 == 0:
				GameFeel.spark(get_parent(), position + Vector2(-facing * 8, -70), RED, 6)
	if move.id != &"the_list":
		return
	_float_to(reading_height, delta)
	var target := find_target()
	if target == null:
		return
	face(target)
	velocity.x = move_toward(velocity.x, signf(target.global_position.x - global_position.x) * 60.0, 300.0 * delta)
	_clock -= delta
	if _clock > 0.0:
		return
	if _left <= 0:
		current_move.active = 0.0  # that was the last name
		return
	_left -= 1
	_clock = name_every
	var speed := (target as CharacterBody2D).velocity.x if target is CharacterBody2D else 0.0
	var at := clampf(target.global_position.x + speed * APPROVED_IN, arena.x + 16.0, arena.y - 16.0)
	StrikeLine.warn(get_parent(), Vector2(at, _floor_y - 300.0), Vector2.DOWN, 300.0,
		{"wait": APPROVED_IN + 0.14, "damage": 11, "bite": bite, "color": RED, "source": self})


func _float_to(height: float, _delta: float) -> void:
	velocity.y = clampf((_floor_y - height - position.y) * 7.0, -320.0, 320.0)


func _move_ended(move: EnemyMove) -> void:
	if move.id == &"question":
		braced = _was_braced
		sprite.self_modulate = Color.WHITE
	elif move.id == &"the_list":
		expose(move.recovery)


# --- Taking hits --------------------------------------------------------------

func lowest_hp() -> int:
	return 1 if questioning else max_hp / 2


func _on_damaged(_hit: HitInfo) -> void:
	if frozen or hp > lowest_hp():
		return
	hp = maxi(hp, lowest_hp())  # hits do more while she reels
	frozen = true
	current_move = null
	_queue.clear()
	_enter(State.IDLE)
	sprite.self_modulate = Color.WHITE
	if questioning:
		stopped.emit()
	else:
		halfway.emit()


## Nothing destroys her. What would have is the hit that stops her.
func _die(hit: HitInfo) -> void:
	hp = lowest_hp()
	_on_damaged(hit)


## Half of it is over, and she has begun to wonder.
func wonder() -> void:
	questioning = true
	poise = poise_max
	_moves = 0
	frozen = false
