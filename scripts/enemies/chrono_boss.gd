class_name ChronoBoss
extends BossBody
## Chrono, in the square where time tore (Chapter 5, "The Stopped Hour").
## Elegant, bored, always one step behind you or one step ahead. Everything he
## does is in the Scar's emerald. Beaten, not killed. Poise and parries: BossBody.
##
## Moveset (sheet: assets/enemies/chrono)
##   cuts         two measured cuts, three in the last stand. The first passes over
##                a crouch
##   surge        a low dash that leaves copies of him behind. Jump or roll it.
##                WEAK POINT: if it hits nobody he has nothing left for a moment
##   blink        gone, and there behind you with the second cut. Parry it
##   echoes       three blades of light when you keep away. They crawl through a
##                stasis pocket, so that's a place to stand
##   fracture     red flash: goes through a guard. Roll it
##   rewind       from 65% health. He leaves a mark where he stands. A little later
##                he is back on it, sword first. WEAK POINT: be near the mark and
##                hit him as he lands: he has to arrive, he can't choose to
##   time rift    from 30%: a ring runs out along the floor both ways. Jump it or
##                roll through it, or everything is slow for a while. He is wide
##                open after it either way

## He has left a mark he will come back to.
signal marked(at: Vector2)
## He has anchored the player to a spot and will rewind them back there.
signal hero_marked(at: Vector2)
signal hero_rewound(to: Vector2)
signal hero_slipped
## The arena changes: the pockets open (the second half) or the rift does.
signal pockets_open
signal rift_open

const EMERALD := StasisPocket.EMERALD
const GHOST_FOR := 0.45
## How long the mark lies there before he is back on it.
const MARK_WAITS := 3.2
## How long a player-rewind anchor waits before snapping them back.
const HERO_MARK_WAITS := 3.2
const LEASH_SLOW := 1.4
const ECHO_SLOW := 1.2
const LANDS_OPEN := 1.5
const WAVE_SPEED := 300.0
const SLOWED_FOR := 2.6

@export var close_range := 52.0

## Where the mark is (level position), while there is one.
var echo := Vector2.INF
## Where the player is anchored (world position), while a Time Leash is active.
var hero_echo := Vector2.INF
## The arena's edges, so that he never blinks into a wall. The fight sets them.
var arena := Vector2(-INF, INF)

var _echo_left := 0.0
var _hero_echo_left := 0.0
var _last_pick: StringName = &""
var _shots := 0
var _shot_clock := 0.0
var _ghost_clock := 0.0
var _ghosts: Array[Dictionary] = []
var _rifts := 0

var _cut_1 := EnemyMove.make(&"cut_1", {
	"anim": &"slash_1", "windup": 0.42, "active": 0.14, "recovery": 0.14, "cooldown": 0.0,
	"hitbox": Rect2(6, -62, 68, 20), "damage": 10, "knockback": Vector2(120, -40),
})
var _cut_2 := EnemyMove.make(&"cut_2", {
	"anim": &"slash_2", "windup": 0.4, "active": 0.18, "recovery": 0.7, "cooldown": 0.9,
	"hitbox": Rect2(4, -78, 58, 74), "damage": 14, "knockback": Vector2(210, -230),
	"launches": true, "hitstop": 0.1, "shake": 3.0,
})
var _surge := EnemyMove.make(&"surge", {
	"anim": &"surge", "windup": 0.6, "active": 0.4, "recovery": 0.55, "cooldown": 1.0, "armour": true,
	"hitbox": Rect2(0, -34, 64, 34), "damage": 15, "knockback": Vector2(240, -200),
	"launches": true, "lunge": 480.0, "stuck": 1.35, "shake": 3.0,
})
var _blink := EnemyMove.make(&"blink", {
	"anim": &"rewind", "windup": 0.34, "active": 0.1, "recovery": 0.05, "cooldown": 0.0, "armour": true,
})
var _echoes := EnemyMove.make(&"echoes", {
	"anim": &"cast", "windup": 0.55, "active": 0.66, "recovery": 0.5, "cooldown": 1.3,
})
var _fracture := EnemyMove.make(&"fracture", {
	"anim": &"fracture", "windup": 0.66, "active": 0.24, "recovery": 0.8, "cooldown": 1.2, "armour": true,
	"hitbox": Rect2(2, -74, 60, 74), "damage": 18, "knockback": Vector2(260, -240),
	"launches": true, "unblockable": true, "lunge": 300.0, "hitstop": 0.12, "shake": 4.0,
})
var _pockets := EnemyMove.make(&"pockets", {
	"anim": &"rift", "windup": 1.1, "active": 0.3, "recovery": 0.5, "cooldown": 0.6, "armour": true,
})
var _mark := EnemyMove.make(&"mark", {
	"anim": &"cast", "windup": 0.3, "active": 0.12, "recovery": 0.1, "cooldown": 0.0,
})
var _leash := EnemyMove.make(&"leash", {
	"anim": &"cast", "windup": 0.42, "active": 0.14, "recovery": 0.35, "cooldown": 0.5,
})
var _rewind := EnemyMove.make(&"rewind", {
	"anim": &"slash_2", "windup": 0.42, "active": 0.2, "recovery": 0.6, "cooldown": 0.9, "armour": true,
	"hitbox": Rect2(-44, -78, 100, 78), "damage": 15, "knockback": Vector2(200, -240),
	"launches": true, "hitstop": 0.1, "shake": 3.0,
})
var _time_rift := EnemyMove.make(&"time_rift", {
	"anim": &"rift", "windup": 1.25, "active": 0.4, "recovery": 2.1, "cooldown": 0.8, "armour": true,
})


func move_color(move: EnemyMove) -> Color:
	return Color(1, 0.4, 0.3) if move.unblockable else EMERALD


func _physics_process(delta: float) -> void:
	super(delta)
	for i in range(_ghosts.size() - 1, -1, -1):
		_ghosts[i].left -= delta
		if _ghosts[i].left <= 0.0:
			_ghosts.remove_at(i)
	if has_mark() and not frozen and state != State.DEAD:
		_echo_left -= delta
	if has_hero_mark() and not frozen and state != State.DEAD:
		_hero_echo_left -= delta
		if _hero_echo_left <= 0.0:
			_rewind_hero()


func has_mark() -> bool:
	return echo != Vector2.INF


func has_hero_mark() -> bool:
	return hero_echo != Vector2.INF


func _think(delta: float) -> void:
	if not turned and hp <= max_hp * turns_at:
		_queue.clear()
		_second_half(_pockets)
		return
	if has_mark() and _echo_left <= 0.0:
		_queue.clear()
		_go_back()
		return
	if _carry_on():
		return
	var target := find_target()
	if target == null:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		return
	face(target)
	var dx := absf(target.global_position.x - global_position.x)
	if _cooldown > 0.0:
		state = State.CHASE
		var close := dx <= close_range
		velocity.x = move_toward(velocity.x, 0.0 if close else walk_speed * facing, 600.0 * delta)
		_play(&"guard" if close else &"walk")
		return
	start_move(_pick(dx))


func _pick(dx: float) -> EnemyMove:
	var pick := _echoes
	if desperate and _last_pick != &"time_rift" and (_rifts == 0 or randf() < 0.3):
		pick = _time_rift
	elif not has_hero_mark() and _last_pick != &"leash" and randf() < (0.38 if turned else 0.24):
		pick = _leash
	elif turned and not has_mark() and _last_pick != &"mark" and randf() < 0.45:
		pick = _mark
	elif dx <= close_range + 14.0:
		pick = _cut_1 if _last_pick != &"cut_1" else (_fracture if randf() < 0.5 else _surge)
	elif dx <= 230.0:
		pick = _blink if _last_pick == &"surge" else _surge
	elif _last_pick == &"echoes":
		pick = _blink
	_last_pick = pick.id
	match pick.id:
		&"cut_1":
			_queue = [_cut_2]
			if desperate:
				_queue.push_front(_cut_1)
		&"blink":
			_queue = [_cut_2]
		&"mark":  # and straight at you, so that the mark is behind him
			var chase := _surge if dx > 90.0 else _cut_1
			_queue = [chase]
		&"time_rift":
			_rifts += 1
	return pick


func _punish_heal() -> EnemyMove:
	return _surge


func _answer_to(habit: StringName) -> EnemyMove:
	match habit:
		BossRead.MASHING: return _cut_2
		BossRead.GUARDING: return _fracture
		BossRead.JUMPING: return _cut_2
	return null


## Behind the hero, facing them, inside the arena.
func _step_behind() -> void:
	var target := find_target()
	if target == null:
		return
	leave_ghost()
	var way := (target as HeroController).facing if target is HeroController else facing
	var spot := target.global_position.x - way * 46.0
	if spot < arena.x + 24.0 or spot > arena.y - 24.0:
		spot = target.global_position.x + way * 46.0
	global_position.x = clampf(spot, arena.x + 24.0, arena.y - 24.0)
	face(target)
	Sfx.play_at(&"smoke_vanish", global_position)
	AttackFx.pulse(get_parent(), position + Vector2(0, -36), EMERALD, 40.0)


func _leave_mark() -> void:
	echo = position
	_echo_left = MARK_WAITS * (0.8 if desperate else 1.0)
	Sfx.play_at(&"small_bell", global_position)
	marked.emit(echo)


## Anchors the player's current spot and briefly slows them; when the ring closes,
## they are rewound straight back unless they dodge-roll the snap.
func _mark_hero() -> void:
	var target := find_target() as HeroController
	if target == null or target.state == HeroController.State.DEAD:
		return
	hero_echo = target.global_position
	_hero_echo_left = HERO_MARK_WAITS * (0.8 if desperate else 1.0)
	target.slow_down(0.58, LEASH_SLOW)
	Sfx.play_at(&"small_bell", hero_echo)
	AttackFx.pulse(get_parent(), hero_echo + Vector2(0, -34), EMERALD, 54.0)
	hero_marked.emit(hero_echo)


func _rewind_hero() -> void:
	var to := hero_echo
	hero_echo = Vector2.INF
	_hero_echo_left = 0.0
	var target := find_target() as HeroController
	if target == null or target.state == HeroController.State.DEAD:
		return
	if target.state == HeroController.State.DODGE or target._invulnerable > 0.0:
		Sfx.play_at(&"parry", target.global_position)
		AttackFx.pulse(get_parent(), target.global_position + Vector2(0, -34), Color(0.85, 1.0, 0.94), 48.0)
		hero_slipped.emit()
		return
	AttackFx.pulse(get_parent(), target.global_position + Vector2(0, -34), EMERALD, 56.0)
	target.global_position = Vector2(clampf(to.x, arena.x + 24.0, arena.y - 24.0), to.y)
	target.velocity = Vector2.ZERO
	Sfx.play_at(&"bell_toll", target.global_position)
	AttackFx.pulse(get_parent(), target.global_position + Vector2(0, -34), EMERALD, 72.0)
	GameFeel.shake(3.0, 0.22)
	hero_rewound.emit(to)


## Back to the mark, whether he likes it or not. The cue is the mark itself: its
## ring has closed.
func _go_back() -> void:
	leave_ghost()
	position = echo
	velocity = Vector2.ZERO
	echo = Vector2.INF
	face(find_target())
	Sfx.play_at(&"bell_toll", global_position)
	AttackFx.pulse(get_parent(), position + Vector2(0, -36), EMERALD, 60.0)
	_last_pick = &"mark"
	start_move(_rewind)
	# Whoever waited here for him gets him before he has found his feet.
	expose(LANDS_OPEN)


## A copy of him as he stands now, fading.
func leave_ghost() -> void:
	if sprite.sprite_frames:
		_ghosts.append({"tex": sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame),
			"at": global_position, "facing": facing, "left": GHOST_FOR})


func _move_started(move: EnemyMove) -> void:
	match move.id:
		&"blink":
			_step_behind()
		&"surge":
			_ghost_clock = 0.0
		&"echoes":
			_shots = 4 if turned else 3
			_shot_clock = 0.0
		&"mark":
			_leave_mark()
		&"leash":
			_mark_hero()
		&"pockets":
			pace = 0.9
			Sfx.play(&"overcharge")
			GameFeel.shake(4.0, 0.4)
			AttackFx.pulse(get_parent(), position + Vector2(0, -40), EMERALD, 120.0)
			pockets_open.emit()
		&"time_rift":
			Sfx.play(&"overcharge")
			GameFeel.shake(5.0, 0.5)
			for dir: float in [-1.0, 1.0]:
				var ring := Bolt.fire(get_parent(), position + Vector2(dir * 24, 0), Vector2(dir * WAVE_SPEED, 0), {
					"ground": true, "size": Vector2(26, 34), "damage": 13, "life": 4.0, "color": EMERALD,
					"knockback": Vector2(120, -160), "source": self, "sfx": &"shock_slam" if dir > 0.0 else &"",
				})
				ring.add_to_group(&"time_rift")
			rift_open.emit()


func _active_tick(move: EnemyMove, delta: float) -> void:
	match move.id:
		&"surge", &"fracture":
			velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
			_ghost_clock -= delta
			if _ghost_clock <= 0.0:
				_ghost_clock = 0.07
				leave_ghost()
		&"echoes":
			_shot_clock -= delta
			if _shots > 0 and _shot_clock <= 0.0:
				_shot_clock = 0.18
				_shots -= 1
				_throw_echo()


func _throw_echo() -> void:
	var muzzle := global_position + Vector2(facing * 34, -46)
	var aim := Vector2(facing, 0)
	var target := find_target()
	if target:
		aim = (target.global_position + Vector2(0, -34) - muzzle).normalized()
		if signf(aim.x) != facing:
			aim = Vector2(facing, 0)
	var bolt := Bolt.fire(get_parent(), muzzle, aim * 260.0, {"damage": 7, "source": self, "color": EMERALD, "size": Vector2(20, 4)})
	bolt.add_to_group(&"chrono_echo")


func _move_ended(move: EnemyMove) -> void:
	if move.id == &"time_rift":
		expose(move.recovery - 0.2)


## What the ring does besides hurting: the fight calls it when it lands.
func drag_down(who: HeroController) -> void:
	who.slow_down(0.5, SLOWED_FOR)


func stagger(time: float) -> void:
	super(time)
	echo = Vector2.INF  # knocked off his count: that way back is gone
	hero_echo = Vector2.INF
	_hero_echo_left = 0.0


func _on_last_stand() -> void:
	_rifts = 0


func _windup_tick(move: EnemyMove, _delta: float) -> void:
	if move.id in [&"time_rift", &"pockets"]:
		_flash_color = EMERALD
		GameFeel.shake(1.0, 0.05)


func _draw() -> void:
	super()
	var here := global_position
	for g in _ghosts:
		var tex: Texture2D = g.tex
		var sheet := SpriteSheet.load_sheet(sprite_sheet)
		draw_set_transform(g.at - here, 0.0, Vector2(g.facing, 1))
		draw_texture(tex, -sheet.anchor, Color(0.35, 1.0, 0.75, 0.55 * g.left / GHOST_FOR))
	draw_set_transform(Vector2.ZERO)
	if has_mark():
		var at := echo - position
		var t := clampf(_echo_left / MARK_WAITS, 0.0, 1.0)
		draw_line(at, at + Vector2(0, -72), Color(EMERALD, 0.35), 10.0)
		draw_line(at, at + Vector2(0, -72), Color(0.85, 1.0, 0.94, 0.8), 1.5)
		draw_arc(at + Vector2(0, -36), 12.0 + 34.0 * t, 0.0, TAU, 32, EMERALD, 2.0)
		draw_line(at + Vector2(-22, -1), at + Vector2(22, -1), EMERALD, 2.0)
	if has_hero_mark():
		var hat := hero_echo - here
		var ht := clampf(_hero_echo_left / HERO_MARK_WAITS, 0.0, 1.0)
		draw_circle(hat + Vector2(0, -34), 10.0, Color(EMERALD, 0.18))
		draw_arc(hat + Vector2(0, -34), 10.0 + 36.0 * ht, 0.0, TAU, 32, Color(0.85, 1.0, 0.94, 0.9), 2.0)
		draw_line(hat + Vector2(-24, -1), hat + Vector2(24, -1), EMERALD, 2.5)
		for i in 12:
			var w := Vector2.from_angle(TAU * i / 12.0 - PI / 2.0)
			draw_line(hat + Vector2(0, -34) + w * 14.0, hat + Vector2(0, -34) + w * 19.0, Color(EMERALD, 0.7), 1.0)
		var target := find_target() as HeroController
		if target:
			var hpos := target.global_position - here + Vector2(0, -34)
			draw_dashed_line(hat + Vector2(0, -34), hpos, Color(EMERALD, 0.55), 1.5, 6.0)
			draw_arc(hpos, 18.0 + 18.0 * ht, 0.0, TAU, 24, Color(EMERALD, 0.75), 1.5)
	if current_move and state == State.WINDUP and current_move.id == &"time_rift":
		# The ring that says how long is left before it runs out along the floor.
		var t := clampf(_state_time / current_move.windup, 0.0, 1.0)
		draw_arc(Vector2(0, -36), 130.0 * (1.0 - t) + 14.0, 0.0, TAU, 48, Color(EMERALD, 0.4 + 0.6 * t), 2.0)
		for i in 12:
			var way := Vector2.from_angle(TAU * i / 12.0 - PI / 2.0)
			if i / 12.0 < t:
				draw_line(Vector2(0, -36) + way * 48.0, Vector2(0, -36) + way * 56.0, Color(0.85, 1.0, 0.94), 2.0)
