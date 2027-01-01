class_name Tailor
extends BossBody
## The Tailor, who stitches ripped-out Broken Skulls implants to skin under Ward-7 (Kuro's
## side mission, "Thirty-Two"), wearing the ones that didn't sell. Each part of
## the health bar is somebody from Kuro's family, and each has a way in:
##
##   GENZO  the uncle: slow and planted. Hits from the front hardly count, and he
##          turns round late. Get behind him, or parry
##   ISE    the aunt: keeps away and throws needles. She can't throw what is
##          close to her
##   HARU   the grandmother: gone in a puff, and back on your left. Always the
##          left. Face it and guard
##   SUZU   the sister: two quick cuts, and then the small hop, because the ware
##          goes before she does and she has to catch up. In the hop she's in the
##          air: hit her there. It's what Kuro told her, in the long hall
##
## Between two of them the fight stops while Kuro says who it was (TailorFight).

signal style_broken(style: int)

enum { GENZO, ISE, HARU, SUZU }

## Share of the health bar left when each one breaks.
const BREAKS_AT: Array[float] = [0.78, 0.56, 0.35, 0.0]
const SUZU_SHEET := "res://assets/npcs/suzu/anims.json"
const SUZU_LIGHT := Color(1.5, 1.9, 2.3, 0.75)

const THREAD := Color(1.0, 0.84, 0.5)
## Which side of the hero the grandmother comes back on.
const HER_SIDE := -1.0

## Genzo: share of a hit from the front that counts.
@export_range(0.0, 1.0, 0.05) var from_the_front := 0.18
## Genzo: seconds between one look round and the next.
@export var turn_every := 1.1
## Ise: how far off she likes to be, and how close is too close.
@export var throwing_range := 210.0
@export var too_close := 70.0
## Haru: seconds out of sight.
@export var gone_for := 0.75
## Suzu: seconds the hop lasts, and how long the Tailor reels if caught in it.
@export var hop_time := 0.5
@export var caught_for := 1.2
@export var arena := Vector2(0, 1000)

var style := GENZO
var out_of_sight := false

var _broken := false
var _turn := 0.0
var _hops := 0
var _last: StringName = &""
## Suzu, over the Tailor: her own body for the moves he has on.
var _suzu: AnimatedSprite2D

# --- Genzo
var _shoulder := EnemyMove.make(&"shoulder", {
	"anim": &"shield_bash", "windup": 0.62, "active": 0.35, "recovery": 0.7, "cooldown": 0.8, "armour": true, "lunge": 250.0,
	"hitbox": Rect2(0, -62, 48, 58), "damage": 14, "knockback": Vector2(280, -160), "launches": true, "shake": 3.5,
})
var _stamp := EnemyMove.make(&"stamp", {
	"anim": &"shock_slam", "windup": 0.78, "active": 0.16, "recovery": 0.85, "cooldown": 0.9, "armour": true,
	"hitbox": Rect2(-30, -44, 80, 44), "damage": 13, "knockback": Vector2(150, -220), "launches": true, "shake": 4.5,
})
var _swat := EnemyMove.make(&"swat", {
	"anim": &"baton_1", "windup": 0.5, "active": 0.14, "recovery": 0.5, "cooldown": 0.7, "armour": true,
	"hitbox": Rect2(4, -60, 66, 22), "damage": 11, "knockback": Vector2(200, -90),
})
# --- Ise
var _needles := EnemyMove.make(&"needles", {
	"anim": &"sidearm", "windup": 0.5, "active": 0.12, "recovery": 0.35, "cooldown": 0.55,
})
var _low_needle := EnemyMove.make(&"low_needle", {
	"anim": &"baton_1", "windup": 0.55, "active": 0.12, "recovery": 0.4, "cooldown": 0.6,
})
# --- Haru
var _vanish := EnemyMove.make(&"vanish", {
	"anim": &"guard", "windup": 0.28, "active": 9.0, "recovery": 0.0, "cooldown": 0.0, "armour": true,
})
var _behind_you := EnemyMove.make(&"behind_you", {
	"anim": &"baton_3", "windup": 0.42, "active": 0.16, "recovery": 0.55, "cooldown": 0.35,
	"hitbox": Rect2(2, -64, 62, 56), "damage": 15, "knockback": Vector2(230, -120), "shake": 3.0,
})
var _again := EnemyMove.make(&"again", {
	"anim": &"baton_1", "windup": 0.3, "active": 0.14, "recovery": 0.6, "cooldown": 0.5, "lunge": 120.0,
	"hitbox": Rect2(2, -62, 62, 46), "damage": 12, "knockback": Vector2(220, -120),
})
# --- Suzu
var _one := EnemyMove.make(&"one", {
	"anim": &"baton_1", "windup": 0.34, "active": 0.12, "recovery": 0.05, "cooldown": 0.0, "lunge": 170.0,
	"hitbox": Rect2(2, -58, 58, 46), "damage": 9, "knockback": Vector2(90, -30),
})
var _two := EnemyMove.make(&"two", {
	"anim": &"baton_3", "windup": 0.24, "active": 0.12, "recovery": 0.05, "cooldown": 0.0, "lunge": 170.0,
	"hitbox": Rect2(2, -58, 58, 46), "damage": 9, "knockback": Vector2(90, -30),
})
var _catch_up := EnemyMove.make(&"catch_up", {
	"anim": &"walk", "windup": 0.08, "active": 0.5, "recovery": 0.0, "cooldown": 0.0, "lunge": 60.0,
})
var _late := EnemyMove.make(&"late", {
	"anim": &"baton_3", "windup": 0.2, "active": 0.16, "recovery": 0.6, "cooldown": 0.35, "lunge": 150.0,
	"hitbox": Rect2(2, -68, 64, 62), "damage": 15, "knockback": Vector2(240, -130), "shake": 3.0,
})
var _across := EnemyMove.make(&"across", {
	"anim": &"baton_1", "windup": 0.42, "active": 0.3, "recovery": 0.2, "cooldown": 0.15, "lunge": 460.0,
	"hitbox": Rect2(-8, -54, 58, 48), "damage": 12, "knockback": Vector2(200, -110),
})
## What Suzu does while the Tailor does it.
const HER_MOVES := {
	&"one": &"light1", &"two": &"light2", &"catch_up": &"rise", &"late": &"heavy", &"across": &"petal_step",
}


func _ready() -> void:
	super()
	late_swings = 0.1


func move_color(_move: EnemyMove) -> Color:
	return THREAD


## The next one's reflexes, once Kuro has said goodbye to the last.
func wear(next: int) -> void:
	style = next
	_broken = false
	_last = &""
	_queue.clear()
	poise = poise_max
	appear()
	match style:
		ISE:
			walk_speed = 120.0
			braced = 0.75
		HARU:
			walk_speed = 90.0
			braced = 0.8
		SUZU:
			walk_speed = 150.0
			braced = 0.8
			show_suzu()


func _think(delta: float) -> void:
	var target := find_target()
	if target == null or absf(target.global_position.y - global_position.y) > 200.0:
		state = State.IDLE
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		return
	_turn -= delta
	if style != GENZO or _turn <= 0.0:
		_turn = turn_every
		face(target)
	if style != GENZO and _carry_on():
		return
	match style:
		GENZO: _genzo(target, delta)
		ISE: _ise(target, delta)
		HARU: _haru(delta)
		SUZU: _as_suzu(target, delta)


func _genzo(target: Node2D, delta: float) -> void:
	var dx := (target.global_position.x - global_position.x) * facing
	if _cooldown > 0.0 or dx < 0.0:
		_go(walk_speed if dx > 60.0 else 0.0, delta)
		return
	var pick := _shoulder
	if dx < 74.0:
		pick = _swat if _last != &"swat" else _stamp
	elif _last == &"shoulder":
		pick = _stamp
	_begin(pick)


func _ise(target: Node2D, delta: float) -> void:
	var gap := absf(target.global_position.x - global_position.x)
	if gap < too_close and _hops < 2 and _cooldown <= 0.0:
		_hop(target)
		return
	if _cooldown > 0.0:
		_go(-walk_speed * 0.6 if gap < throwing_range * 0.7 else 0.0, delta)
		return
	if gap < too_close:  # caught: nothing left but a bad swing
		_hops = 0
		_begin(_again)
		return
	var pick := _needles if _last != &"needles" or randf() < 0.4 else _low_needle
	_hops = maxi(_hops - 1, 0) if gap > throwing_range else _hops
	_begin(pick)


func _haru(delta: float) -> void:
	if _cooldown > 0.0:
		_go(0.0, delta)
		return
	_begin(_vanish)


## Her form, always the same way round: one, two, the hop, and the late one.
func _as_suzu(target: Node2D, delta: float) -> void:
	var gap := absf(target.global_position.x - global_position.x)
	if _cooldown > 0.0 or (gap > 90.0 and gap < 170.0):
		_go(walk_speed if gap > 60.0 else 0.0, delta)
		return
	if gap >= 170.0:
		_queue.assign([_catch_up])
		_begin(_across)
		return
	_catch_up.active = hop_time
	_queue.assign([_two, _catch_up, _late])
	_begin(_one)


func _go(speed: float, delta: float) -> void:
	state = State.CHASE
	velocity.x = move_toward(velocity.x, speed * facing, 700.0 * delta)
	_play(&"walk" if absf(speed) > 1.0 else &"idle")


func _begin(move: EnemyMove) -> void:
	_last = move.id
	start_move(move)


## Ise steps back out of reach, over the hero if there's a wall behind her.
func _hop(target: Node2D) -> void:
	_hops += 1
	_cooldown = 0.25
	_puff()
	var away := signf(global_position.x - target.global_position.x)
	var to := target.global_position.x + away * throwing_range
	if to < arena.x + 40.0 or to > arena.y - 40.0:
		to = target.global_position.x - away * throwing_range
	global_position.x = clampf(to, arena.x + 40.0, arena.y - 40.0)
	face(target)
	_puff()


func _move_started(move: EnemyMove) -> void:
	match move.id:
		&"stamp":
			for dir in [-1, 1]:
				Bolt.fire(get_parent(), global_position + Vector2(dir * 26, 0), Vector2(dir * 230, 0), {
					"ground": true, "size": Vector2(20, 24), "damage": roundi(9 * power), "life": 1.6, "color": THREAD, "bite": bite,
					"knockback": Vector2(130, -190), "launches": true, "source": self, "sfx": &"shock_slam" if dir == 1 else &"",
				})
		&"needles":
			var fan := [-0.16, 0.0] if not desperate else [-0.3, -0.13, 0.03]
			for angle: float in fan:
				_throw(Vector2(facing, 0).rotated(angle * facing) * 330.0, -34.0)
		&"low_needle":
			_throw(Vector2(facing * 260.0, 0), -12.0)
		&"vanish":
			_disappear()
		&"catch_up":
			hop(move.active)


func _throw(velocity_: Vector2, height: float) -> void:
	Bolt.fire(get_parent(), global_position + Vector2(facing * 26, height), velocity_, {
		"size": Vector2(14, 3), "damage": roundi(9 * power), "life": 2.2, "color": THREAD, "bite": bite, "source": self,
	})


# --- Haru's quiet step ------------------------------------------------------

func _disappear() -> void:
	out_of_sight = true
	visual.visible = false
	hurtbox.set_deferred(&"monitorable", false)
	_puff()


func appear() -> void:
	if not out_of_sight:
		return
	out_of_sight = false
	visual.visible = true
	hurtbox.set_deferred(&"monitorable", true)


func _active_tick(move: EnemyMove, _delta: float) -> void:
	if move.id != &"vanish":
		return
	var target := find_target()
	if target == null:
		return
	# A thread catches the light where she is going to be.
	var at := target.global_position.x + HER_SIDE * 40.0
	if at < arena.x + 24.0:
		at = target.global_position.x - HER_SIDE * 40.0  # there's a wall on the left
	if _state_time < gone_for * (0.8 if desperate else 1.0):
		if Engine.get_physics_frames() % 4 == 0:
			GameFeel.spark(get_parent(), Vector2(at, position.y - randf_range(4.0, 62.0)), THREAD, 1)
		return
	global_position.x = at
	appear()
	_puff()
	face(target)
	current_move = null
	_enter(State.IDLE)
	_cooldown = 0.0
	_queue.assign([_again] if desperate else [])
	start_move(_behind_you)


func _puff() -> void:
	Sfx.play_at(&"dodge", global_position)
	GameFeel.spark(get_parent(), position + Vector2(0, -34), Color(0.36, 0.3, 0.42), 20)
	GameFeel.spark(get_parent(), position + Vector2(0, -24), THREAD, 8)


func _punish_heal() -> EnemyMove:
	return [_shoulder, _needles, null, _across][style]


func _answer_to(habit: StringName) -> EnemyMove:
	match habit:
		BossRead.MASHING: return [_swat, _again, _again, _late][style]
	return null


# --- Suzu, over him -----------------------------------------------------------

func show_suzu() -> void:
	if _suzu:
		return
	_suzu = AnimatedSprite2D.new()
	SpriteSheet.load_sheet(SUZU_SHEET).apply_to(_suzu)
	var light := CanvasItemMaterial.new()
	light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_suzu.material = light
	_suzu.modulate = Color(SUZU_LIGHT, 0.0)
	visual.add_child(_suzu)
	_suzu.play(&"idle")
	_suzu.create_tween().tween_property(_suzu, ^"modulate:a", SUZU_LIGHT.a, 0.6)
	sprite.create_tween().tween_property(sprite, ^"self_modulate", Color(0.55, 0.52, 0.6), 0.6)


## Makes somebody on stage in a cutscene (StoryScene) into light, slowly.
static func as_light(actor: Node2D) -> void:
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	(actor.get_node(^"Sprite") as AnimatedSprite2D).material = glow
	actor.modulate = Color(SUZU_LIGHT, 0.0)
	actor.create_tween().tween_property(actor, ^"modulate:a", SUZU_LIGHT.a, 1.4)


## One small hop, on the spot or along the floor: for the move, and for a scene.
func hop(seconds: float) -> void:
	Sfx.play_at(&"jump", global_position)
	var t := create_tween()
	t.tween_property(visual, ^"position:y", -20.0, seconds * 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(visual, ^"position:y", 0.0, seconds * 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func start_move(move: EnemyMove) -> void:
	super(move)
	if _suzu and HER_MOVES.has(move.id):
		var anim: StringName = HER_MOVES[move.id]
		var frames := _suzu.sprite_frames
		_suzu.play(anim)
		var takes := current_move.windup + current_move.active + 0.15
		_suzu.speed_scale = frames.get_frame_count(anim) / frames.get_animation_speed(anim) / takes


func _process(_delta: float) -> void:
	if _suzu == null or state in [State.WINDUP, State.ATTACK, State.DEAD]:
		return
	var anim: StringName = &"hurt" if state in [State.STAGGER, State.HURT] else (&"run" if absf(velocity.x) > 20.0 and not frozen else &"idle")
	if _suzu.animation != anim and state != State.RECOVER:
		_suzu.speed_scale = 1.0
		_suzu.play(anim)
	if anim == &"run" and _suzu.animation == anim:
		SpriteSheet.keep_step(_suzu, velocity.x)


## She's the last to go: she stands there a moment longer than he does.
func _die(hit: HitInfo) -> void:
	super(hit)
	visual.position.y = 0.0
	if _suzu:
		_suzu.reparent(get_parent())
		_suzu.play(&"idle")
		_suzu.speed_scale = 1.0
		var t := _suzu.create_tween()
		t.tween_interval(0.7)
		t.tween_property(_suzu, ^"modulate:a", 0.0, 0.9)
		t.tween_callback(_suzu.queue_free)
		_suzu = null


# --- Taking hits --------------------------------------------------------------

func take_hit(hit: HitInfo) -> bool:
	if out_of_sight:
		return false
	if style == SUZU and state == State.ATTACK and current_move and current_move.id == &"catch_up":
		return _caught(hit)
	if style != GENZO or state in [State.RECOVER, State.STAGGER] or not hit_from_front(hit):
		return super(hit)
	var soft := hit.copy()
	soft.damage = maxi(roundi(hit.damage * from_the_front / braced), 1)
	Sfx.play_at(&"enemy_block", global_position)
	return super(soft)


## Hit in the middle of the hop, with nothing under her feet.
func _caught(hit: HitInfo) -> bool:
	var landed := super.take_hit(hit)
	if state == State.DEAD:
		return landed
	Sfx.play_at(&"poise_break", global_position)
	GameFeel.hitstop(0.1)
	AttackFx.impact(get_parent(), global_position + Vector2(0, -40), SUZU_LIGHT, 40.0)
	current_move = null
	visual.position.y = 0.0
	stagger(caught_for)
	return landed


## Each of them has a way in of their own (see the top).
func _on_weak_spot(hit: HitInfo) -> bool:
	match style:
		GENZO:
			return not hit_from_front(hit)
		ISE:
			return is_busy() and hit.source != null and absf(hit.source.global_position.x - global_position.x) < too_close
		HARU:
			return state == State.STAGGER
		SUZU:
			return state == State.ATTACK and current_move != null and current_move.id == &"catch_up"
	return false


func lowest_hp() -> int:
	return roundi(max_hp * BREAKS_AT[style])


func _on_damaged(_hit: HitInfo) -> void:
	if style < SUZU and not _broken and hp <= lowest_hp():
		_broken = true
		frozen = true
		current_move = null
		_queue.clear()
		_enter(State.IDLE)
		style_broken.emit(style)
