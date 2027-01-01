class_name HeroController
extends CharacterBody2D
## The hero the player controls. One scene serves every hero: the look,
## stats and moveset come from a HeroData resource, swapped on hero switch.
##
## Beyond running, jumping and attack chains, a hero can (if its HeroData
## allows and its sheet has the animation): dash-attack, dodge-roll, guard and
## parry into a counter, grab and climb ledges, dive from the air, launch
## upward, and spend a full ember meter on a super.

signal died
## The lead fell but someone else took over (no checkpoint).
signal fell_back(fallen: HeroData)
signal hero_applied(hero: HeroData)
signal hit_landed(target: Node, hit: HitInfo)
signal ember_changed(value: float)
signal parried
## A perfect dodge: who had swung at the hero.
signal dodged_past(who: Node)
signal aegis_broken

enum State { MOVE, ATTACK, HURT, KNOCKDOWN, DEAD, DASH, DODGE, GUARD, LEDGE, CLIMB, ACTION }

## Edge of light on a hero who is past caring (fury).
const FURY_RIM := Color(1.0, 0.16, 0.22, 1.0)
const FLASH_SHADER := preload("res://shaders/hit_flash.gdshader")
const COYOTE_TIME := 0.1
const JUMP_BUFFER := 0.12
const SWITCH_COOLDOWN := 0.4
## How long a fallen hero lies there before the next one tags in.
const FALL_SWITCH_DELAY := 0.9
const LAYER_WORLD := 1
const LAYER_PLATFORM := 1 << 5
const DASH_COOLDOWN := 0.45
## The roll: how long it lasts, how much of the end is spent slowing down, and
## how soon another may follow. Nothing can hit the hero for the whole of it.
const DODGE_TIME := 0.34
const DODGE_SLOW := 0.1
const DODGE_AGAIN := 0.16
## A hit that would have landed this soon after the roll began is a perfect
## dodge: time slows for a moment and the counter is ready.
const PERFECT_DODGE := 0.2
const EMBER_PER_PERFECT := 15.0
const PARRY_WINDOW := 0.16
const COUNTER_WINDOW := 0.6
## Share of a boss hit that gets through a guard that isn't a parry.
const CHIP := 0.2
## Share of any hit that armour can't take away, however good the armour is. Without
## it, an hour's gear turned every ordinary enemy's hit into 1 damage.
const ARMOUR_LIMIT := 0.45
## How long after a dash light still does the hero's dash_follow move.
const FOLLOW_WINDOW := 0.22
## Crouching: how far down has to be held, and how much less keeps it going, so
## a stick near the edge doesn't flicker. Running wins over a stick that is only
## a little below level.
const CROUCH_PRESS := 0.6
const CROUCH_KEEP := 0.4
## How long getting back up shows.
const STAND_TIME := 0.06
## Extra damage, as a share of a hit. They add up: a critical hit from behind
## does 1 + 0.5 + 0.75 times its damage.
const BACKSTAB := 0.5
const CRIT := 0.75
const MARK_BONUS := 0.5
const STATIC_BONUS := 0.45
## After a parry every hit does this much more, for PARRY_EDGE_TIME seconds. The
## next parry moves one step up and starts the clock again. Being hurt ends it.
const PARRY_EDGE: Array[float] = [0.0, 0.3, 0.5, 0.7]
const PARRY_EDGE_TIME := 4.0
## A boss's blow that catches the hero in the middle of a swing does this much more.
const CAUGHT := 1.9
const EDGE_COLOR := Color(1.0, 0.85, 0.35)
const HARD_LANDING_SPEED := 590.0
## An attack pressed this long before the hero is free to swing still comes out:
## during a roll, a landing, a flinch or the end of the last attack.
const ATTACK_BUFFER := 0.15
## A combo carries on if the next press comes this soon after a swing ends.
const CHAIN_WINDOW := 0.22
## Slightly wider window when the finished swing opens a pause-combo branch.
const DELAY_WINDOW := 0.34
## An attack that would fall just short steps in this far (px) to connect.
const STEP_IN := 36.0
const EMBER_MAX := 100.0
const EMBER_PER_HIT := 4.0
const EMBER_PER_PARRY := 25.0

@export var hero: HeroData
## Follow Party.lead and switch when it changes.
@export var follow_party := true
## Off in the hub: Tab / RB does nothing and the HUD hides the bench.
@export var can_switch := true
## Off in the hub: attacks, supers, dashes, dodges and guard do nothing.
@export var can_attack := true
## On in a duel: if this hero falls, nobody tags in for them.
var fights_alone := false
## Past caring (Kuro against the last of the Tailor's styles, TailorFight): hits
## count this many times over, and blows hurt but don't stop anybody. 1 is off.
var fury := 1.0:
	set(v):
		if (v > 1.0) != (fury > 1.0):
			var mat := sprite.material as ShaderMaterial
			if v > 1.0:
				_calm_rim = mat.get_shader_parameter(&"rim_color")
			mat.set_shader_parameter(&"rim_color", FURY_RIM if v > 1.0 else _calm_rim)
		fury = v
var _calm_rim: Variant

var input: HeroInput = LocalInput.new()
var state := State.MOVE
var facing := 1
var hp := 100
var current_attack: AttackData
## Super meter, filled by landing hits and parries.
var ember := 0.0
## Off in tests that count damage to the point.
static var crits := true
## How many parries in a row the hero is riding (see PARRY_EDGE).
var edge := 0
var _edge_time := 0.0
var _burst: SuperBurst

var _coyote := 0.0
var _jump_buffer := 0.0
var _takeoff_time := 0.0
var _jump_cut_done := true
var _buffered_attack: StringName = &""
var _hit_this_attack: Array = []
## The swing's light/particles have played for the current attack.
var _swing_fx_done := false
var _state_time := 0.0
var _invulnerable := 0.0
var _switch_cooldown := 0.0
var _drop_timer := 0.0
var _flash := 0.0
var _was_on_floor := true
var _land_time := 0.0
var _land_anim: StringName = &"land"
var _turn_time := 0.0
var _crouching := false
var _stand_time := 0.0
var _stop_time := 0.0
var _start_time := 0.0
var _dash_cooldown := 0.0
var _dodge_cooldown := 0.0
var _dodge_was_perfect := false
var _air_dash_used := false
var _air_jumps_used := 0
var _air_jump_refunded := false
var _air_jump_time := 0.0
var _hover_attack := false
var _counter_time := 0.0
var _follow_time := 0.0
## The last attack button pressed and how much longer it counts.
var _want: StringName = &""
var _want_time := 0.0
## The swing that just ended, and how much longer the combo can go on from it.
var _chain: AttackData
var _chain_time := 0.0
var _hover_left := 0.0
var _hovering := false
## Jump was pressed in the air, and is still held.
var _hover_asked := false
var _regrab_block := 0.0
var _ledge_point := Vector2.ZERO
var _climb_start := Vector2.ZERO
var _climb_end := Vector2.ZERO
var _climb_duration := 0.35
var _last_fall_speed := 0.0
## Share of the hero's running speed left while something slows them (slow_down()).
var _drag := 1.0
var _drag_time := 0.0
var _action_anim: StringName = &""
var _debug_rect := Rect2()
var _lifesteal_pool := 0.0
var stats := EquipStats.new()

@onready var body_shape: CollisionShape2D = $Body
@onready var visual: Node2D = $Visual
@onready var sprite: AnimatedSprite2D = $Visual/Sprite
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hurt_shape: CollisionShape2D = $Hurtbox/Shape


func _ready() -> void:
	add_to_group(&"hero")
	var mat := ShaderMaterial.new()
	mat.shader = FLASH_SHADER
	sprite.material = mat
	sprite.animation_finished.connect(_on_animation_finished)
	sprite.frame_changed.connect(_on_frame_changed)
	if follow_party:
		Party.lead_changed.connect(_on_lead_changed)
		if Party.lead:
			hero = Party.lead
	Party.equipment_changed.connect(_refresh_equipment)
	Party.leveled_up.connect(_on_leveled_up)
	Party.hp_changed.connect(_on_party_hp_changed)
	Party.consumable_used.connect(_on_consumable_used)
	if hero:
		apply_hero(hero)


## Swap in another hero's look, stats and moves, keeping position and momentum.
func apply_hero(data: HeroData) -> void:
	var switching := hero != null and hero != data and is_inside_tree()
	hero = data
	var sheet := SpriteSheet.load_sheet(hero.sprite_sheet)
	if sheet:
		sheet.borrow(&"crouch", hero.crouch_frames)
		sheet.apply_to(sprite)
	var body := RectangleShape2D.new()
	body.size = hero.body_size
	body_shape.shape = body
	body_shape.position = Vector2(0, -hero.body_size.y / 2.0)
	hurt_shape.shape = RectangleShape2D.new()
	_crouching = false
	_stand_time = 0.0
	_size_hurtbox()
	hp = Party.get_hp(hero.id) if Party.get_hero(hero.id) else hero.max_hp
	_follow_time = 0.0
	_lifesteal_pool = 0.0
	_hovering = false
	_hover_left = hero.hover_time
	_refresh_equipment()
	current_attack = null
	if state == State.DEAD:  # a fallen hero's replacement stands up
		_enter(State.MOVE)
	if state in [State.ATTACK, State.DASH, State.DODGE, State.GUARD, State.LEDGE, State.CLIMB, State.ACTION]:
		_enter(State.MOVE)
	_play(&"idle")
	if switching and is_on_floor() and has_anim(&"tag_in"):
		play_action(&"tag_in")
	hero_applied.emit(hero)


## The part that can be hit is lower while crouching. The body that bumps into
## walls stays the same, so nobody can get stuck standing up.
func _size_hurtbox() -> void:
	var hurt := hero.body_size + Vector2(6, 4)
	if _crouching:
		hurt.y = minf(hurt.y, hero.crouch_height)
	(hurt_shape.shape as RectangleShape2D).size = hurt
	hurt_shape.position = Vector2(0, -hurt.y / 2.0)


func is_crouching() -> bool:
	return _crouching


func _set_crouching(on: bool) -> void:
	if on == _crouching:
		return
	_crouching = on
	_stand_time = 0.0 if on else STAND_TIME
	_size_hurtbox()


func _wants_crouch(axis: float) -> bool:
	if not is_on_floor() or not has_anim(&"crouch"):
		return false
	var down := input.down_strength()
	if _crouching:
		return down >= CROUCH_KEEP and down >= absf(axis) * 0.6
	return down >= CROUCH_PRESS and down >= absf(axis)


## True if the current hero's sheet has this animation.
func has_anim(anim: StringName) -> bool:
	return sprite.sprite_frames != null and sprite.sprite_frames.has_animation(anim)


## Play a one-off animation (pick up, victory, interact) that holds the hero
## still until it ends. Ignored mid-attack or while hurt.
func play_action(anim: StringName) -> void:
	if not has_anim(anim) or state not in [State.MOVE, State.ACTION]:
		return
	_action_anim = anim
	_enter(State.ACTION)
	_play(anim, true)


func _physics_process(delta: float) -> void:
	_state_time += delta
	_coyote = maxf(_coyote - delta, 0.0)
	_invulnerable = maxf(_invulnerable - delta, 0.0)
	_switch_cooldown = maxf(_switch_cooldown - delta, 0.0)
	_drop_timer = maxf(_drop_timer - delta, 0.0)
	_takeoff_time = maxf(_takeoff_time - delta, 0.0)
	_land_time = maxf(_land_time - delta, 0.0)
	_turn_time = maxf(_turn_time - delta, 0.0)
	_stop_time = maxf(_stop_time - delta, 0.0)
	_stand_time = maxf(_stand_time - delta, 0.0)
	_start_time = maxf(_start_time - delta, 0.0)
	_dash_cooldown = maxf(_dash_cooldown - delta, 0.0)
	_dodge_cooldown = maxf(_dodge_cooldown - delta, 0.0)
	_air_jump_time = maxf(_air_jump_time - delta, 0.0)
	_counter_time = maxf(_counter_time - delta, 0.0)
	if edge > 0:
		_edge_time -= delta
		if _edge_time <= 0.0:
			edge = 0
		queue_redraw()
	_follow_time = maxf(_follow_time - delta, 0.0)
	_chain_time = maxf(_chain_time - delta, 0.0)
	_want_time = maxf(_want_time - delta, 0.0)
	for button: StringName in [&"attack_light", &"attack_heavy"]:
		if input.just_pressed(button):
			_want = button
			_want_time = ATTACK_BUFFER
	_regrab_block = maxf(_regrab_block - delta, 0.0)
	collision_mask = LAYER_WORLD | (0 if _drop_timer > 0.0 else LAYER_PLATFORM)

	match state:
		State.MOVE:
			_state_move(delta)
		State.ATTACK:
			_state_attack(delta)
		State.DASH:
			_state_dash(delta)
		State.DODGE:
			_state_dodge(delta)
		State.GUARD:
			_state_guard(delta)
		State.LEDGE:
			_state_ledge()
		State.CLIMB:
			_state_climb()
		State.ACTION:
			_apply_gravity(delta)
			velocity.x = move_toward(velocity.x, 0.0, hero.ground_decel * delta)
			if sprite.animation != _action_anim or not sprite.is_playing():
				_enter(State.MOVE)  # never get stuck if the action anim was replaced
			if _counter_time > 0.0 and input.just_pressed(&"attack_light") and hero.counter_move != &"":
				_counter_time = 0.0
				_try_attack(hero.counter_move)
		State.HURT:
			_apply_gravity(delta)
			velocity.x = move_toward(velocity.x, 0.0, hero.ground_decel * 0.5 * delta)
			if _state_time >= _hurt_time:
				_enter(State.MOVE)
		State.KNOCKDOWN:
			_apply_gravity(delta)
			if is_on_floor():
				velocity.x = move_toward(velocity.x, 0.0, hero.ground_decel * delta)
				if _state_time > 0.55 and sprite.animation != &"get_up":
					if has_anim(&"get_up"):
						_play(&"get_up", true)
					else:
						_invulnerable = 0.5
						_enter(State.MOVE)
		State.DEAD:
			_apply_gravity(delta)
			velocity.x = move_toward(velocity.x, 0.0, hero.ground_decel * delta)

	if _drag_time > 0.0:
		_drag_time -= delta
		if _drag_time <= 0.0:
			_drag = 1.0
	if velocity.y > 0.0:
		_last_fall_speed = velocity.y
	if state != State.CLIMB:
		move_and_slide()
	var on_floor := is_on_floor() if state != State.CLIMB else false
	if state != State.MOVE or not on_floor:  # attacks, jumps and hits stand the hero up
		_set_crouching(false)
	if on_floor:
		_air_dash_used = false
		_air_jumps_used = 0
		_air_jump_refunded = false
		_hover_left = hero.hover_time
		_hover_attack = false
		_air_jump_time = 0.0
		if not _was_on_floor and state == State.MOVE:
			var hard := _last_fall_speed >= HARD_LANDING_SPEED and has_anim(&"hard_land")
			_land_anim = &"hard_land" if hard else &"land"
			_land_time = 0.3 if hard else 0.08
			Sfx.play(&"land_hard" if hard else &"land")
			if hard:
				velocity.x = 0.0
				GameFeel.shake(1.2)
		_last_fall_speed = 0.0
	_was_on_floor = on_floor
	visual.scale.x = facing
	_update_flash(delta)
	input.end_frame()
	if Combat.debug_draw or _debug_rect.has_area():
		queue_redraw()


# --- Movement -----------------------------------------------------------

## Run at this share of the usual speed for a while: thick air, stopped time. The
## dodge isn't touched, so there's always a way out. The strongest one counts.
func slow_down(share: float, seconds: float) -> void:
	_drag = minf(_drag, share) if _drag_time > 0.0 else share
	_drag_time = maxf(_drag_time, seconds)


func is_slowed() -> bool:
	return _drag_time > 0.0


func _state_move(delta: float) -> void:
	var axis := input.move_axis()
	var on_floor := is_on_floor()
	_set_crouching(_wants_crouch(axis))
	if absf(axis) > 0.2:
		var new_facing := 1 if axis > 0.0 else -1
		if new_facing != facing and on_floor and absf(velocity.x) > 60.0:
			_turn_time = 0.12
		if absf(velocity.x) < 12.0 and on_floor:
			_start_time = 0.1
		facing = new_facing
	elif on_floor and absf(velocity.x) > hero.run_speed * 0.7:
		_stop_time = 0.16
	var target := axis * hero.run_speed * stats.speed_mult * _drag
	if not on_floor and not _hovering:
		target *= hero.air_speed
	var accel := hero.ground_accel if on_floor else hero.air_accel
	if on_floor and absf(axis) < 0.2:
		accel = hero.ground_decel
	if _crouching:
		target = 0.0
		accel = hero.ground_decel
	if _land_time > 0.0 and _land_anim == &"hard_land":
		target = 0.0
	velocity.x = move_toward(velocity.x, target, accel * delta)

	if on_floor:
		_coyote = COYOTE_TIME
	_jump_buffer = JUMP_BUFFER if input.just_pressed(&"jump") else maxf(_jump_buffer - delta, 0.0)
	if _jump_buffer > 0.0 and on_floor and input.is_held(&"move_down") and _on_platform():
		_drop_timer = 0.2
		_jump_buffer = 0.0
		_play(&"drop_through", true)
	elif _jump_buffer > 0.0 and _coyote > 0.0:
		velocity.y = -hero.jump_velocity
		if has_anim(&"jump_squat"):
			_takeoff_time = 0.07
			_play(&"jump_squat", true)
		_jump_buffer = 0.0
		_coyote = 0.0
		_jump_cut_done = false
		Sfx.play(&"jump")
	elif input.just_pressed(&"jump") and not on_floor and _air_jumps_used < hero.air_jumps:
		_air_jumps_used += 1
		velocity.y = -hero.air_jump_velocity
		_jump_buffer = 0.0
		_jump_cut_done = true
		Sfx.play(&"double_jump")
		if hero.air_jump_anim != &"" and has_anim(hero.air_jump_anim):
			_air_jump_time = 0.24
			_play(hero.air_jump_anim, true)
		GameFeel.spark(get_parent(), global_position + Vector2(0, -6), hero.accent, 14)
		AttackFx.flash_light(get_parent(), global_position + Vector2(0, -10), hero.accent, 1.1, 56.0, 0.2)
	# Let go early for a short hop.
	if not _jump_cut_done and velocity.y < 0.0 and not input.is_held(&"jump"):
		velocity.y *= 0.45
		_jump_cut_done = true
	_apply_gravity(delta)
	_hover(delta, on_floor)

	if can_attack:
		if _wants(&"attack_light"):
			if _follow_time > 0.0 and hero.get_move(hero.dash_follow):
				_start_follow()
			elif _counter_time > 0.0 and hero.counter_move != &"":
				_counter_time = 0.0
				_try_attack(hero.counter_move)
			else:
				_try_attack(_carry_on(&"next_light", &"delay_light", hero.ground_light if on_floor else hero.air_light))
			return
		if _wants(&"attack_heavy"):
			if on_floor and input.is_held(&"move_up") and hero.up_heavy != &"":
				_try_attack(hero.up_heavy)
			else:
				_try_attack(_carry_on(&"next_heavy", &"delay_heavy", hero.ground_heavy if on_floor else hero.air_heavy))
			return
		if input.just_pressed(&"super") and _start_super():
			return
		if input.just_pressed(&"dash") and _can_dash(on_floor):
			_start_dash()
			return
		if input.just_pressed(&"dodge") and _can_dodge():
			_start_dodge(axis)
			return
		if input.is_held(&"guard") and on_floor and hero.can_guard and has_anim(&"block"):
			_enter(State.GUARD)
			velocity.x = 0.0
			_play(&"block", true)
			return
	if input.just_pressed(&"cycle_item") and follow_party:
		Party.cycle_quick_item()
	if input.just_pressed(&"use_item") and follow_party and Party.use_consumable():
		return
	if input.just_pressed(&"switch_hero") and _switch_cooldown <= 0.0 and follow_party and can_switch:
		_switch_cooldown = SWITCH_COOLDOWN
		if Party.cycle_lead():
			Sfx.play(&"hero_switch")
			GameFeel.spark(get_parent(), global_position + Vector2(0, -24), hero.accent, 24)
			if state != State.MOVE:  # the new hero is tagging in; don't play over it
				return
	if not on_floor and velocity.y > 0.0 and _try_grab_ledge(axis):
		return

	if _takeoff_time > 0.0 and sprite.animation == &"jump_squat":
		pass
	elif on_floor:
		if _land_time > 0.0:
			_play(_land_anim)
		elif _crouching:
			_play(&"crouch")
		elif _turn_time > 0.0 and has_anim(&"turn"):
			_play(&"turn")
		elif absf(velocity.x) > 12.0 and not _pushing_wall():
			_play(&"idle_to_run" if _start_time > 0.0 and has_anim(&"idle_to_run") else &"run")
		elif _stop_time > 0.0 and has_anim(&"run_stop"):
			_play(&"run_stop")
		elif _stand_time > 0.0 and sprite.animation == &"crouch":
			sprite.frame = 0  # back up through the first frame
		else:
			_play(&"idle")
	elif _drop_timer > 0.0 and sprite.animation == &"drop_through":
		pass
	elif _air_jump_time > 0.0 and hero.air_jump_anim != &"" and sprite.animation == hero.air_jump_anim:
		pass
	elif _hovering and has_anim(&"hover"):
		_play(&"hover")
	elif velocity.y < -125.0:
		_play(&"rise")
	elif velocity.y < 125.0:
		_play(&"apex")
	else:
		_play(&"fall")


## Running into something solid. The wall takes the hero's speed away every
## frame and the stick gives a little back, so speed alone looks like running.
func _pushing_wall() -> bool:
	return is_on_wall() and velocity.x * get_wall_normal().x < 0.0


func _apply_gravity(delta: float) -> void:
	if is_on_floor() and velocity.y >= 0.0:
		return
	var g := hero.gravity
	if velocity.y > 0.0:
		g *= hero.fall_gravity_scale
	velocity.y = minf(velocity.y + g * delta, hero.max_fall_speed)


## How fast the thrusters stop a rise or a fall.
const HOVER_CATCH := 5000.0

## Not a double jump: pressing jump again in the air and holding it lights the
## thrusters, and the hero hangs there until they burn out or the button is let
## go. Touching the ground or a ledge fills them again.
func _hover(delta: float, on_floor: bool) -> void:
	if on_floor or not input.is_held(&"jump"):
		_hover_asked = false
	elif input.just_pressed(&"jump") and _coyote <= 0.0 and _takeoff_time <= 0.0:
		# About to land: that press is for the next jump (see JUMP_BUFFER).
		_hover_asked = not test_move(global_transform, Vector2(0, maxf(velocity.y, 0.0) * JUMP_BUFFER))
	var on := _hover_asked and _hover_left > 0.0 and _drop_timer <= 0.0
	if on:
		if not _hovering:
			Sfx.play(&"hover")
		_hover_left -= delta
		velocity.y = move_toward(velocity.y, hero.hover_sink, HOVER_CATCH * delta)
		if int(_hover_left * 60.0) % 5 == 0:
			GameFeel.spark(get_parent(), global_position + Vector2(-facing * 5, -3), _attack_color(), 2)
	_hovering = on


func _on_platform() -> bool:
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var other := col.get_collider() as CollisionObject2D
		if other and other.collision_layer & LAYER_PLATFORM and col.get_normal().y < -0.5:
			return true
	return false


# --- Dash, dodge, guard -------------------------------------------------

func _can_dash(on_floor: bool) -> bool:
	return hero.dash_move != &"" and _dash_cooldown <= 0.0 and (on_floor or not _air_dash_used) \
		and hero.get_move(hero.dash_move) != null


## How far a dash_follow move looks for somebody to hit.
const FOLLOW_REACH := 110.0

func _start_dash() -> void:
	_buffered_attack = &""
	var from_hover := _hovering and hero.hover_attack_move != &"" and hero.get_move(hero.hover_attack_move) != null
	var move := hero.get_move(hero.hover_attack_move) if from_hover else hero.get_move(hero.dash_move)
	if move.projectile_speed > 0.0:
		# A ranged special on the dash button (Sakura Wave / Volt hover Plasma Beam).
		if not is_on_floor() and not from_hover:
			_air_dash_used = true
		_coyote = 0.0
		_dash_cooldown = DASH_COOLDOWN
		_start_attack(move)
		_hover_attack = from_hover
		return
	var axis := input.move_axis()
	if absf(axis) > 0.2:
		facing = 1 if axis > 0.0 else -1
	current_attack = move
	_hit_this_attack.clear()
	_enter(State.DASH)
	current_attack = move
	_coyote = 0.0
	if not is_on_floor():
		_air_dash_used = true
	_invulnerable = maxf(_invulnerable, hero.dash_time)
	velocity = Vector2(hero.dash_speed * facing, 0.0)
	_play(move.animation, true)
	if hero.dash_smoke:
		Sfx.play(&"smoke_vanish")
		AttackFx.smoke(get_parent(), global_position + Vector2(0, -26), 16)
		return
	Sfx.play(&"flame_dash")
	AttackFx.swing(get_parent(), Combat.hitbox_rect(move.hitbox, global_position, facing), facing, _attack_color(), true)
	# A light that travels with the hero for the length of the dash.
	AttackFx.flash_light(self, Vector2(0, -28), _attack_color(), 1.6, 80.0, hero.dash_time + 0.15)


func _state_dash(delta: float) -> void:
	velocity.y = 0.0
	if hero.dash_follow != &"" and input.just_pressed(&"attack_light"):
		_buffered_attack = hero.dash_follow
	if _state_time < hero.dash_time:
		velocity.x = hero.dash_speed * facing
		if hero.dash_smoke:
			if int(_state_time * 60.0) % 2 == 0:
				AttackFx.smoke(get_parent(), global_position + Vector2(-facing * 6, -26), 4)
			return
		_do_hits(current_attack)
		if int(_state_time * 60.0) % 3 == 0:
			GameFeel.spark(get_parent(), global_position + Vector2(-facing * 8, -24), _attack_color(), 3)
	else:
		velocity.x = move_toward(velocity.x, 0.0, hero.ground_decel * delta)
		_debug_rect = Rect2()
		if _buffered_attack != &"" and _buffered_attack == hero.dash_follow:
			_dash_cooldown = DASH_COOLDOWN
			_start_follow()
		elif _state_time > hero.dash_time + 0.08:
			_dash_cooldown = DASH_COOLDOWN
			_follow_time = FOLLOW_WINDOW if hero.dash_follow != &"" else 0.0
			_enter(State.MOVE)


## Out of the smoke and at whoever is closest, whichever side they're on.
func _start_follow() -> void:
	_follow_time = 0.0
	var move := hero.get_move(hero.dash_follow)
	if move == null:
		_enter(State.MOVE)
		return
	var side := 0
	var closest := FOLLOW_REACH
	for box in Combat.query(get_world_2d(), Rect2(global_position - Vector2(FOLLOW_REACH, 70), Vector2(FOLLOW_REACH * 2.0, 80)), Combat.LAYER_ENEMY_HURTBOX):
		var dx := box.global_position.x - global_position.x
		if absf(dx) < closest:
			closest = absf(dx)
			side = 1 if dx >= 0.0 else -1
	_start_attack(move, side)
	if side != 0:  # just enough of a lunge to reach them
		velocity.x = facing * maxf(move.lunge, sqrt(1.2 * hero.ground_decel * maxf(closest - 30.0, 0.0)))


func _can_dodge() -> bool:
	return is_on_floor() and hero.can_dodge and _dodge_cooldown <= 0.0 and has_anim(&"dodge")


func _start_dodge(axis: float) -> void:
	if absf(axis) > 0.2:
		facing = 1 if axis > 0.0 else -1
	_enter(State.DODGE)
	_dodge_was_perfect = false
	_invulnerable = maxf(_invulnerable, DODGE_TIME)
	velocity.x = hero.dodge_speed * facing
	_play(&"dodge", true)
	Sfx.play(&"dodge")


func _state_dodge(delta: float) -> void:
	_apply_gravity(delta)
	# Full speed for most of the roll, then down to a run.
	if _state_time < DODGE_TIME - DODGE_SLOW:
		velocity.x = hero.dodge_speed * facing
		if int(_state_time * 60.0) % 4 == 0 and is_on_floor():
			GameFeel.spark(get_parent(), global_position + Vector2(-facing * 6, -4), Color(0.8, 0.8, 0.9, 0.5), 2)
	else:
		velocity.x = move_toward(velocity.x, hero.run_speed * 0.6 * facing, hero.dodge_speed * 6.0 * delta)
	if _state_time >= DODGE_TIME:
		_dodge_cooldown = hero.dodge_cooldown
		_enter(State.MOVE)


## Something would have hit, had the hero not just rolled: slow motion for a
## blink, some super meter, and the counter as if it had been parried.
func _perfect_dodge(hit: HitInfo) -> void:
	_dodge_was_perfect = true
	_counter_time = COUNTER_WINDOW + DODGE_TIME
	_invulnerable = maxf(_invulnerable, DODGE_TIME)
	_set_ember(ember + EMBER_PER_PERFECT)
	Sfx.play(&"parry", -3.0, 1.35)
	GameFeel.hitstop(0.14)
	AttackFx.flash_light(self, Vector2(0, -28), hero.accent, 1.8, 90.0, 0.3)
	GameFeel.spark(get_parent(), global_position + Vector2(0, -30), hero.accent, 18)
	if is_instance_valid(hit.source):
		dodged_past.emit(hit.source)


func _state_guard(delta: float) -> void:
	_apply_gravity(delta)
	velocity.x = move_toward(velocity.x, 0.0, hero.ground_decel * delta)
	if not input.is_held(&"guard") or not is_on_floor():
		_enter(State.MOVE)
		return
	if sprite.animation != &"block_hit" and sprite.animation != &"parry":
		_play(&"block")
	if input.just_pressed(&"dodge") and _can_dodge():
		_start_dodge(input.move_axis())


# --- Ledges -------------------------------------------------------------

## While falling against a wall, look for a corner right at the hands and
## hang from it. The window is small on purpose: the ledge top has to be within
## LEDGE_ABOVE px above the hands or LEDGE_BELOW px below them, and the wall
## has to touch the body, so heroes never snatch a ledge out of reach.
const LEDGE_ABOVE := 6
const LEDGE_BELOW := 4
const LEDGE_SIDE_GAP := 2.0

func _try_grab_ledge(axis: float) -> bool:
	if not hero.can_grab_ledges or _regrab_block > 0.0 or not has_anim(&"ledge_grab"):
		return false
	if absf(axis) < 0.2 or (1 if axis > 0.0 else -1) != facing:
		return false
	var space := get_world_2d().direct_space_state
	var hand_y := global_position.y - hero.get_ledge_reach()
	var probe_x := global_position.x + facing * (hero.body_size.x * 0.5 + LEDGE_SIDE_GAP)
	# Wall just below the hands, free space just above it: find the top edge.
	if not _solid_at(space, Vector2(probe_x, hand_y + LEDGE_BELOW)):
		return false
	for up in range(0, LEDGE_BELOW + LEDGE_ABOVE + 1):
		var y := hand_y + LEDGE_BELOW - up
		if not _solid_at(space, Vector2(probe_x, y)):
			var ledge_y := y + 1.0
			var wall_x := _find_wall_edge_x(space, probe_x, ledge_y + 1.0)
			if _solid_at(space, Vector2(wall_x + facing * 2.0, ledge_y - 10.0)) or _solid_at(space, Vector2(wall_x + facing * 10.0, ledge_y - 30.0)):
				return false
			_ledge_point = Vector2(wall_x, ledge_y)
			global_position = Vector2(wall_x - facing * (hero.body_size.x * 0.5), ledge_y + hero.get_ledge_reach())
			velocity = Vector2.ZERO
			_air_dash_used = false
			_air_jumps_used = 0
			_air_jump_refunded = false
			_hover_left = hero.hover_time
			_enter(State.LEDGE)
			_play(&"ledge_grab", true)
			Sfx.play(&"ledge_grab")
			return true
	return false


func _find_wall_edge_x(space: PhysicsDirectSpaceState2D, probe_x: float, y: float) -> float:
	var q := PhysicsRayQueryParameters2D.create(Vector2(global_position.x, y), Vector2(probe_x, y), LAYER_WORLD, [get_rid()])
	var hit := space.intersect_ray(q)
	return hit["position"].x if not hit.is_empty() else probe_x


func _solid_at(space: PhysicsDirectSpaceState2D, p: Vector2) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = p
	q.collision_mask = LAYER_WORLD
	q.exclude = [get_rid()]
	return not space.intersect_point(q, 1).is_empty()


func _state_ledge() -> void:
	velocity = Vector2.ZERO
	if input.just_pressed(&"jump") or input.is_held(&"move_up") or \
			(absf(input.move_axis()) > 0.2 and (1 if input.move_axis() > 0.0 else -1) == facing and _state_time > 0.25):
		Sfx.play(&"ledge_climb")
		if has_anim(&"climb_up"):
			_start_climb()
		else:
			_finish_climb()
	elif input.is_held(&"move_down") or (absf(input.move_axis()) > 0.2 and (1 if input.move_axis() > 0.0 else -1) != facing):
		_regrab_block = 0.35
		_enter(State.MOVE)


func _start_climb() -> void:
	_climb_start = global_position
	_climb_end = Vector2(_ledge_point.x + facing * (hero.body_size.x * 0.5 + 2.0), _ledge_point.y - 1.0)
	var frames := sprite.sprite_frames.get_frame_count(&"climb_up")
	var fps := sprite.sprite_frames.get_animation_speed(&"climb_up")
	_climb_duration = maxf(float(frames) / maxf(fps, 1.0), 0.1)
	_enter(State.CLIMB)
	_play(&"climb_up", true)


func _state_climb() -> void:
	velocity = Vector2.ZERO
	var t := clampf(_state_time / _climb_duration, 0.0, 1.0)
	# Rise first so feet reach the ledge top by the crouch frame, then glide forward over the corner.
	var ty := smoothstep(0.0, 0.55, t)
	var tx := smoothstep(0.20, 0.60, t)
	global_position = Vector2(lerpf(_climb_start.x, _climb_end.x, tx), lerpf(_climb_start.y, _climb_end.y, ty))


func _finish_climb() -> void:
	global_position = Vector2(_ledge_point.x + facing * (hero.body_size.x * 0.5 + 2.0), _ledge_point.y - 1.0)
	velocity = Vector2.ZERO
	_was_on_floor = true
	_last_fall_speed = 0.0
	_enter(State.MOVE)
	_play(&"idle", true)


# --- Attacks ------------------------------------------------------------

## Spends a full meter. Also cuts any swing short, so it fits into a combo.
func _start_super() -> bool:
	var move := hero.get_move(hero.super_move) if hero.super_move != &"" else null
	if move == null or ember < EMBER_MAX:
		return false
	_set_ember(0.0)
	Sfx.play(&"swing_super")
	_invulnerable = 1.4
	GameFeel.shake(2.0)
	_start_attack(move)
	_burst = SuperBurst.begin(get_parent(), position, _attack_color(), move.hitbox if facing > 0 else Rect2(-move.hitbox.end.x, move.hitbox.position.y, move.hitbox.size.x, move.hitbox.size.y), move.projectile_speed <= 0.0)
	return true


## An attack button was pressed just now, or a moment ago while the hero was busy.
func _wants(button: StringName) -> bool:
	if _want != button or _want_time <= 0.0:
		return false
	_want_time = 0.0
	return true


## The next swing of the combo, if the last one has only just ended. Takes the
## pause-combo branch (delay_link) when defined, otherwise the normal link.
func _carry_on(link: StringName, delay_link: StringName, first: StringName) -> StringName:
	if _chain_time <= 0.0 or _chain == null or _chain.airborne == is_on_floor():
		return first
	var delayed: StringName = _chain.get(delay_link)
	if delayed != &"" and hero.get_move(delayed):
		return delayed
	var next: StringName = _chain.get(link)
	return next if next != &"" and hero.get_move(next) else first


## A ground attack is over: back to moving, with the combo still open for a beat.
func _end_attack() -> void:
	_chain = current_attack
	var has_delay := _chain != null and (_chain.delay_light != &"" or _chain.delay_heavy != &"")
	_chain_time = DELAY_WINDOW if has_delay else CHAIN_WINDOW
	_enter(State.MOVE)


func _try_attack(move_id: StringName) -> void:
	var move := hero.get_move(move_id)
	if move:
		_start_attack(move)


## side: which way to face, if that isn't up to the stick.
func _start_attack(move: AttackData, side := 0) -> void:
	current_attack = move
	_hit_this_attack.clear()
	_swing_fx_done = false
	_buffered_attack = &""
	_want_time = 0.0
	_chain_time = 0.0
	_enter(State.ATTACK)
	current_attack = move
	var axis := input.move_axis()
	if side != 0:
		facing = side
	elif absf(axis) > 0.2:
		facing = 1 if axis > 0.0 else -1
	if move.lunge > 0.0:
		velocity.x = maxf(move.lunge, _step_in(move)) * facing
	elif is_on_floor():
		velocity.x *= 0.3
	if move.rise != 0.0:
		velocity.y = move.rise
	_play(move.animation, true)


## The speed that carries a ground attack to somebody just out of its reach, or 0
## when there's nobody to reach (or no floor to step on).
func _step_in(move: AttackData) -> float:
	if move.airborne or move.until_landing or move.projectile_speed > 0.0 or not is_on_floor():
		return 0.0
	var rect := Combat.hitbox_rect(move.hitbox, global_position, facing)
	for i in 4:
		var step := STEP_IN * i / 3.0
		if Combat.query(get_world_2d(), Rect2(rect.position + Vector2(step * facing, 0), rect.size), Combat.LAYER_ENEMY_HURTBOX).is_empty():
			continue
		if step == 0.0 or not test_move(global_transform.translated(Vector2((step + 8.0) * facing, -2)), Vector2(0, 12)):
			return 0.0
		return sqrt(2.0 * hero.ground_decel * 0.6 * (step + 4.0))
	return 0.0


## The follow-through of a ground attack gives way to whatever the player does
## next, so a finished swing never holds the hero in place.
func _cut_short(move: AttackData, frame: int) -> bool:
	if move.airborne or move.until_landing or move.id == hero.super_move or frame <= move.active_end \
			or _buffered_attack != &"" or not is_on_floor():
		return false
	if input.just_pressed(&"jump"):
		_end_attack()
		_jump_buffer = JUMP_BUFFER
		return true
	if input.just_pressed(&"dash") and _can_dash(true):
		_start_dash()
		return true
	if frame > move.active_end + 1 and absf(input.move_axis()) > 0.5:
		_end_attack()
		return true
	return false


func _state_attack(delta: float) -> void:
	var move := current_attack
	if move.until_landing:
		velocity.x = move_toward(velocity.x, 0.0, hero.air_accel * delta)
		velocity.y = maxf(velocity.y, move.rise)
		if is_on_floor() and _state_time > 0.02:
			GameFeel.shake(move.shake)
			Sfx.play(&"slam")
			AttackFx.impact(get_parent(), global_position + Vector2(0, -6), _attack_color(), 30.0)
			_do_hits(move)
			_land_anim = &"hard_land" if has_anim(&"hard_land") else &"land"
			_land_time = 0.2
			_enter(State.MOVE)
			return
	elif _hover_attack:
		if _hover_left > 0.0:
			_hover_left = maxf(_hover_left - delta, 0.0)
			velocity.y = move_toward(velocity.y, hero.hover_sink, HOVER_CATCH * delta)
			velocity.x = move_toward(velocity.x, input.move_axis() * hero.run_speed * 0.5, hero.air_accel * 0.5 * delta)
			if int(_hover_left * 60.0) % 5 == 0:
				GameFeel.spark(get_parent(), global_position + Vector2(-facing * 5, -3), _attack_color(), 2)
		else:
			_hover_attack = false
			_apply_gravity(delta)
	elif move.airborne:
		_apply_gravity(delta)
		velocity.x = move_toward(velocity.x, input.move_axis() * hero.run_speed * 0.6, hero.air_accel * 0.5 * delta)
		if is_on_floor() and _state_time > 0.12:
			_land_time = 0.08
			_enter(State.MOVE)
			return
	else:
		_apply_gravity(delta)
		velocity.x = move_toward(velocity.x, 0.0, hero.ground_decel * 0.6 * delta)

	if input.just_pressed(&"super") and move.id != hero.super_move and _start_super():
		return
	# A roll gets out of any ground attack except the super.
	if input.just_pressed(&"dodge") and not move.airborne and move.id != hero.super_move and _can_dodge():
		_start_dodge(input.move_axis())
		return

	if input.just_pressed(&"attack_light") and move.next_light != &"":
		_buffered_attack = move.next_light
	elif input.just_pressed(&"attack_heavy") and move.next_heavy != &"":
		_buffered_attack = move.next_heavy

	var frame := sprite.frame
	if move.afterimages and frame <= move.active_end + 1 and int(_state_time * 60.0) % 3 == 0:
		AttackFx.afterimage(get_parent(), sprite, _attack_color())
	if frame >= move.active_start and frame <= move.active_end:
		if not _swing_fx_done:
			_swing_fx_done = true
			if move.id == hero.super_move and is_instance_valid(_burst):
				_burst.position = position
				_burst.strike()
			if move.projectile_speed > 0.0:
				_fire(move)
			else:
				var heavy := move.breaks_aegis or move.launches or move.id == hero.super_move
				if move.pulse:
					Sfx.play(&"emp_pulse")
					AttackFx.pulse(get_parent(), global_position + Vector2(0, -34), _attack_color(), move.hitbox.size.x * 0.5)
				elif move.id != hero.super_move:  # the super has its own sound
					Sfx.play(&"swing_heavy" if heavy else &"swing_light")
				AttackFx.swing(get_parent(), Combat.hitbox_rect(move.hitbox, global_position, facing), facing, _attack_color(), heavy)
			if move.fx_style != &"":
				_flash = maxf(_flash, 0.45)
				AttackFx.combo_finisher(get_parent(), move.fx_style, Combat.hitbox_rect(move.hitbox, global_position, facing), global_position, facing, _attack_color())
		if move.projectile_speed <= 0.0:
			_do_hits(move)
	else:
		_debug_rect = Rect2()

	if _buffered_attack != &"" and frame >= move.cancel_frame:
		var next := hero.get_move(_buffered_attack)
		if next:
			_start_attack(next)
			return
	if move.dash_cancel and frame >= move.cancel_frame and input.just_pressed(&"dash") and _can_dash(is_on_floor()):
		_start_dash()
		return
	_cut_short(move, frame)


func _do_hits(move: AttackData) -> void:
	var rect := Combat.hitbox_rect(move.hitbox, global_position, facing)
	_debug_rect = rect
	projectile_hits(move, rect, _hit_this_attack, facing)


func _fire(move: AttackData) -> void:
	if move.projectile_look == "beam":
		HeroBeam.fire(self, move, _attack_color())
		return
	var wave := HeroWave.new()
	wave.source = self
	wave.move = move
	wave.direction = facing
	wave.color = _attack_color()
	wave.position = global_position + Vector2(move.projectile_offset.x * facing, move.projectile_offset.y)
	get_parent().add_child(wave)
	Sfx.play(&"star_throw" if move.projectile_look == "stars" else &"sakura_wave")
	GameFeel.shake(move.shake * 0.5)


## Hits every enemy hurtbox in rect that isn't in exclude (and adds them to
## it). Used by the hero's own attacks and by projectiles they fire.
func projectile_hits(move: AttackData, rect: Rect2, exclude: Array, direction: int) -> void:
	for box in Combat.query(get_world_2d(), rect, Combat.LAYER_ENEMY_HURTBOX, exclude):
		exclude.append(box)
		var hit := move.make_hit(direction, self)
		var target := box.get_parent()
		hit.is_super = move.id == hero.super_move
		hit.backstab = _is_behind(target, hit)
		hit.crit = crits and not hit.is_super and target is Enemy and randf() < clampf(hero.crit_chance + stats.crit_bonus, 0.0, 1.0)
		var more := PARRY_EDGE[edge] * hero.parry_edge_scale + (stats.parry_edge_bonus if edge > 0 else 0.0)
		if hit.backstab:
			more += BACKSTAB + move.from_behind
		var popped_mark := false
		if target is Enemy and target.is_marked() and (hit.backstab or move.id == hero.dash_follow):
			target.consume_mark()
			popped_mark = true
			more += MARK_BONUS
			hit.crit = true
			hit.note = "AMBUSH" if move.id == hero.dash_follow else "MARKED"
		var popped_static := false
		if move.pops_static and target is Enemy and target.is_static():
			target.consume_static()
			popped_static = true
			more += STATIC_BONUS
			hit.breaks_aegis = true
			hit.note = "STATIC BURST"
		if hit.crit:
			more += CRIT
		hit.damage = roundi((hit.damage + stats.attack) * move.power * fury * (1.0 + more))
		if target and target.has_signal("aegis_broken") and not target.is_connected("aegis_broken", _on_target_aegis_broken):
			target.connect("aegis_broken", _on_target_aegis_broken, CONNECT_ONE_SHOT)
		if box.receive(hit):
			hit_landed.emit(box.get_parent(), hit)
			if move.id != hero.super_move:
				_set_ember(ember + EMBER_PER_HIT * stats.ember_gain_mult)
			if move.airborne and not is_on_floor() and hero.air_hit_lift > 0.0 and not move.until_landing:
				velocity.y = minf(velocity.y, -hero.air_hit_lift)
			if hero.air_jump_on_dive_hit and not _air_jump_refunded and _air_jumps_used > 0 \
					and (move.until_landing or (move.airborne and move.next_light == &"")):
				_air_jumps_used = maxi(_air_jumps_used - 1, 0)
				_air_jump_refunded = true
			if target is Enemy:
				if move.marks_target and not popped_mark:
					target.apply_mark(4.0)
				if move.applies_static and not popped_static:
					target.apply_static(5.0)
			GameFeel.hitstop(hit.hitstop)
			GameFeel.shake(hit.shake)
			if hit.launches or hit.breaks_aegis:
				GameFeel.kick(Vector2(direction, signf(hit.knockback.y) * 0.35 if absf(hit.knockback.y) < absf(hit.knockback.x) else -1.0), hit.shake * 1.3)
			var at := rect.get_center().lerp(box.global_position + Vector2(0, -24), 0.5)
			AttackFx.impact(get_parent(), at, _attack_color(), float(hit.damage), direction)
			if popped_mark:
				GameFeel.spark(get_parent(), at, Color(0.96, 0.25, 0.37), 16)
			if popped_static:
				GameFeel.spark(get_parent(), at, Color(0.22, 0.86, 1.0), 18)
			if stats.lifesteal > 0.0:
				_lifesteal_pool += hit.damage * stats.lifesteal
				var heal := int(_lifesteal_pool)
				if heal > 0:
					_lifesteal_pool -= float(heal)
					hp = mini(hp + heal, Party.max_hp_of(hero.id))
					Party.set_hp(hero.id, hp)


## Whether this hit comes from behind its target: the hero stands at its back and
## swings the way it is looking.
func _is_behind(target: Node, hit: HitInfo) -> bool:
	if target is Enemy:
		return target.facing == hit.facing and not target.hit_from_front(hit)
	return target != null and target.get("facing") == hit.facing


## The colour of this hero's attacks: the weapon's element if it has one.
func _attack_color() -> Color:
	if stats and stats.element_color.a > 0.0:
		return stats.element_color
	return hero.accent


## Fills some of the super meter (a hit on a boss's weak point).
func charge(amount: float) -> void:
	_set_ember(ember + amount)


func _set_ember(value: float) -> void:
	var was_full := ember >= EMBER_MAX
	ember = clampf(value, 0.0, EMBER_MAX)
	if ember >= EMBER_MAX and not was_full:
		Sfx.play(&"ember_full")
	ember_changed.emit(ember)


# --- Taking hits --------------------------------------------------------

var _hurt_time := 0.3

func take_hit(hit: HitInfo) -> bool:
	if state == State.DODGE and _state_time <= hero.perfect_dodge_window and not _dodge_was_perfect:
		_perfect_dodge(hit)
	if state in [State.DEAD, State.CLIMB] or _invulnerable > 0.0:
		return false
	if state == State.GUARD and not hit.unblockable and (hit.facing == 0 or hit.facing == -facing):
		return _guard_hit(hit)
	edge = 0
	queue_redraw()
	var damage := _damage_from(hit)
	var caught := state == State.ATTACK and is_instance_valid(hit.source) and hit.source.has_method(&"was_parried")
	if caught:
		damage = roundi(damage * CAUGHT)
	hp = maxi(hp - damage, 0)
	Party.set_hp(hero.id, hp)
	if hit.ember_drain > 0.0:
		_set_ember(ember - hit.ember_drain)
	_flash = 1.0
	GameFeel.jolt(sprite, 2.0, hit.hitstop)
	var armoured := state == State.ATTACK and current_attack != null and current_attack.armour and not hit.launches and hp > 0
	if not armoured:
		velocity = hit.knockback
		if hit.facing != 0:
			facing = -hit.facing
	GameFeel.damage_number(get_parent(), global_position + Vector2(0, -56), damage, Color(1, 0.4, 0.35), "", "CAUGHT SWINGING" if caught else "")
	if hp <= 0:
		Sfx.play(&"hero_death")
		_enter(State.DEAD)
		_play(&"death" if has_anim(&"death") else &"knockdown", true)
		_fall()
	elif hit.launches:
		Sfx.play(&"hero_hurt", 2.0)
		velocity.y = minf(velocity.y, -220.0) * 1.14  # as high as before gravity went up
		_enter(State.KNOCKDOWN)
		_play(&"knockdown", true)
	elif fury > 1.0 or (state == State.ATTACK and current_attack != null and current_attack.armour):
		Sfx.play(&"hero_hurt")
		velocity.x *= 0.3
	else:
		Sfx.play(&"hero_hurt")
		_hurt_time = hit.hitstun
		_enter(State.HURT)
		_play(&"hurt" if is_on_floor() or not has_anim(&"air_hurt") else &"air_hurt", true)
	return true


## A boss turned this hero's blow aside: no harm done, but the hands are busy.
func thrown_off(time: float, direction: float) -> void:
	if state in [State.DEAD, State.HURT, State.KNOCKDOWN]:
		return
	velocity = Vector2(direction * 190.0, minf(velocity.y, 0.0))
	_hurt_time = time
	_enter(State.HURT)
	_play(&"hurt" if is_on_floor() or not has_anim(&"air_hurt") else &"air_hurt", true)


## What a hit costs in health: stronger in later wards, softened by armour, but
## never by more than ARMOUR_LIMIT (or the hit's own bite) allows.
func _damage_from(hit: HitInfo) -> int:
	var raw := hit.damage
	if is_instance_valid(hit.source) and hit.source is Enemy:
		raw = roundi(raw * (hit.source as Enemy).ward_power())
	return maxi(maxi(1, ceili(raw * maxf(hit.bite, ARMOUR_LIMIT))), raw - stats.defense)


## A hit from the front while guarding: a parry if guard went up just before
## it (stagger the attacker, open the counter window), otherwise a block.
func _guard_hit(hit: HitInfo) -> bool:
	if _state_time <= hero.parry_window + stats.parry_window_bonus and has_anim(&"parry"):
		_play(&"parry", true)
		Sfx.play(&"parry")
		_counter_time = COUNTER_WINDOW
		edge = mini(edge + 1, PARRY_EDGE.size() - 1)
		_edge_time = PARRY_EDGE_TIME
		parried.emit()
		_invulnerable = 0.25
		_set_ember(ember + EMBER_PER_PARRY * stats.ember_gain_mult)
		GameFeel.hitstop(0.12)
		GameFeel.shake(1.5)
		AttackFx.guard_impact(get_parent(), global_position + Vector2(facing * 14, -36), Color(1, 0.95, 0.7), 30.0)
		if hit.source and hit.source.has_method(&"was_parried"):
			hit.source.was_parried(self)  # bosses decide for themselves what a parry does
		elif hit.source and hit.source.has_method(&"stagger"):
			hit.source.stagger(0.9)
		_action_anim = &"parry"
		_enter(State.ACTION)
		_play(&"parry", true)
		return true
	_play(&"block_hit", true)
	Sfx.play(&"guard_block")
	velocity.x = hit.knockback.x * 0.35
	if hit.bite > 0.0 and stats.guard_chip_mult > 0.0:  # a boss's blow comes through the guard a little, but never kills
		hp = maxi(hp - maxi(1, ceili(hit.damage * CHIP * hero.guard_chip_mult * stats.guard_chip_mult)), 1)
		Party.set_hp(hero.id, hp)
	AttackFx.guard_impact(get_parent(), global_position + Vector2(facing * 12, -34), Color(0.7, 0.85, 1.0), float(hit.damage))
	GameFeel.hitstop(0.04)
	return true


## The lead is down. If someone else can still fight they tag in after a beat;
## only when the whole party is down does `died` fire (the level handles the
## checkpoint).
func _fall() -> void:
	if not follow_party or fights_alone or not Party.has_other_living():
		died.emit()
		return
	await get_tree().create_timer(FALL_SWITCH_DELAY, false).timeout
	if state != State.DEAD or not is_inside_tree():
		return
	var fallen := hero
	if Party.fall_back():
		_invulnerable = 1.5
		GameFeel.spark(get_parent(), global_position + Vector2(0, -24), fallen.accent, 24)
		fell_back.emit(fallen)
	else:
		died.emit()


func respawn(at: Vector2) -> void:
	global_position = at
	velocity = Vector2.ZERO
	_drag = 1.0
	_drag_time = 0.0
	Party.restore_hp()
	Sfx.play(&"heal")
	if hero:
		hp = Party.get_hp(hero.id)
	_invulnerable = 1.0
	_lifesteal_pool = 0.0
	_enter(State.MOVE)
	_play(&"idle", true)


# --- Helpers ------------------------------------------------------------

func _enter(new_state: State) -> void:
	state = new_state
	_state_time = 0.0
	if new_state != State.ATTACK:
		current_attack = null
		_hover_attack = false
		_debug_rect = Rect2()
		sprite.speed_scale = 1.0


func _play(anim: StringName, restart := false) -> void:
	if not has_anim(anim):
		return
	# The run is drawn to match run_speed. Stepping faster or slower with the
	# hero (speeding up, a half-tilted stick, a speed bonus) stops the feet sliding.
	if anim == &"run":
		sprite.speed_scale = clampf(absf(velocity.x) / hero.run_speed, 0.5, 1.6)
	elif state == State.ATTACK and current_attack:
		sprite.speed_scale = current_attack.speed_scale
	else:
		sprite.speed_scale = 1.0
	if restart or sprite.animation != anim:
		sprite.play(anim)
		if restart:
			sprite.frame = 0
			sprite.frame_progress = 0.0


## How far behind the hero the foot is as it pushes off in a run.
const RUN_PUSH_BEHIND := 20.0

func _on_frame_changed() -> void:
	if SpriteSheet.pushing_off(sprite) and is_on_floor() and absf(velocity.x) > hero.run_speed * 0.6:
		GameFeel.kick_dust(get_parent(), position + Vector2(-RUN_PUSH_BEHIND * facing, -1), facing)


func _on_animation_finished() -> void:
	match state:
		State.ATTACK:
			if not current_attack or not current_attack.until_landing:
				_end_attack()
		State.CLIMB:
			_finish_climb()
		State.ACTION:
			_enter(State.MOVE)
		State.GUARD:
			_play(&"block", true)
		State.KNOCKDOWN:
			if sprite.animation == &"get_up":
				_invulnerable = 0.5
				_enter(State.MOVE)


func _refresh_equipment() -> void:
	if hero == null:
		return
	stats = Party.stats_for(hero.id)
	hp = Party.get_hp(hero.id)
	var mat := sprite.material as ShaderMaterial
	mat.set_shader_parameter(&"blade_tint", stats.blade_tint)
	mat.set_shader_parameter(&"key_hue", hero.blade_key_hue)
	mat.set_shader_parameter(&"key_width", hero.blade_key_width)
	mat.set_shader_parameter(&"key_min_val", hero.blade_key_bright)


func _on_leveled_up(hero_id: StringName, _level: int) -> void:
	if hero and hero_id == hero.id:
		_flash = 0.8
		GameFeel.spark(get_parent(), global_position + Vector2(0, -30), Color(1, 0.9, 0.5), 30)


func _on_party_hp_changed(hero_id: StringName, value: int, _max_hp: int) -> void:
	if hero and hero_id == hero.id and state != State.DEAD:
		hp = value


func _on_target_aegis_broken(_target: Node) -> void:
	aegis_broken.emit()


func _on_consumable_used(_item: ConsumableData, hero_id: StringName) -> void:
	if hero and hero_id == hero.id:
		play_action(&"use_item")
		GameFeel.spark(get_parent(), global_position + Vector2(0, -30), Color(0.5, 1.0, 0.6), 18)


func _on_lead_changed(data: HeroData) -> void:
	if data == null or data == hero:
		return
	if state == State.MOVE and is_on_floor() and has_anim(&"tag_out"):
		_leave_tag_out()
	apply_hero(data)


## The outgoing hero steps away in a copy of the sprite, so their tag-out plays
## while the new lead takes over at once. (Waiting for it would leave the old
## hero taking the hits, or miss the swap if a hit cut the animation short.)
func _leave_tag_out() -> void:
	var ghost := AnimatedSprite2D.new()
	ghost.sprite_frames = sprite.sprite_frames
	ghost.centered = sprite.centered
	ghost.offset = sprite.offset
	ghost.material = sprite.material.duplicate()
	ghost.z_index = z_index
	get_parent().add_child(ghost)
	ghost.global_transform = sprite.global_transform
	get_parent().move_child(ghost, get_index())
	ghost.play(&"tag_out")
	ghost.animation_finished.connect(ghost.queue_free)
	ghost.create_tween().tween_property(ghost, ^"modulate:a", 0.0, 0.3)


func _update_flash(_delta: float) -> void:
	_flash = maxf(_flash - 9.0 / Engine.physics_ticks_per_second, 0.0)  # runs on through a hit-stop
	# Longer than a few seconds means a scene is keeping them safe: no blinking.
	var blink := _invulnerable > 0.0 and _invulnerable < 5.0 and state in [State.MOVE, State.HURT, State.KNOCKDOWN] \
		and int(_invulnerable * 20.0) % 2 == 0
	(sprite.material as ShaderMaterial).set_shader_parameter(&"flash", _flash)
	var smoke := state == State.DASH and hero.dash_smoke and _state_time < hero.dash_time
	sprite.modulate = Color(1.5, 0.72, 0.72) if fury > 1.0 else Color.WHITE
	sprite.modulate.a = 0.4 if blink else (0.55 if smoke else 1.0)


func _draw() -> void:
	if edge > 0:
		_draw_edge()
	if Combat.debug_draw:
		draw_rect(Rect2(body_shape.position - hero.body_size / 2.0, hero.body_size), Color(0.3, 0.6, 1.0, 0.5), false)
		if _crouching:
			var hurt := (hurt_shape.shape as RectangleShape2D).size
			draw_rect(Rect2(hurt_shape.position - hurt / 2.0, hurt), Color(0.4, 1.0, 0.5, 0.6), false)
		if _debug_rect.has_area():
			draw_rect(Rect2(_debug_rect.position - global_position, _debug_rect.size), Color(1, 0.2, 0.2, 0.5))


## Over the hero's head while a parry's bonus lasts: how much, and for how long.
func _draw_edge() -> void:
	var font := ThemeDB.get_project_theme().default_font if ThemeDB.get_project_theme() else ThemeDB.fallback_font
	var top := -hero.body_size.y - 16.0
	var words := "x%s" % String.num(1.0 + PARRY_EDGE[edge], 2)
	draw_string_outline(font, Vector2(-20, top), words, HORIZONTAL_ALIGNMENT_CENTER, 40, 8, 3, Color(0.05, 0.03, 0.08))
	draw_string(font, Vector2(-20, top), words, HORIZONTAL_ALIGNMENT_CENTER, 40, 8, EDGE_COLOR)
	var left := 24.0 * _edge_time / PARRY_EDGE_TIME
	draw_rect(Rect2(-13, top + 2, 26, 3), Color(0.05, 0.03, 0.08))
	draw_rect(Rect2(-left / 2.0, top + 3, left, 1), EDGE_COLOR)
