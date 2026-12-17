class_name HeroController
extends CharacterBody2D
## The hero the player controls. One scene serves every hero: the look,
## stats and moveset come from a HeroData resource, swapped on hero switch.

signal died
signal hero_applied(hero: HeroData)
signal hit_landed(target: Node, hit: HitInfo)

enum State { MOVE, ATTACK, HURT, KNOCKDOWN, DEAD }

const FLASH_SHADER := preload("res://shaders/hit_flash.gdshader")
const COYOTE_TIME := 0.1
const JUMP_BUFFER := 0.12
const SWITCH_COOLDOWN := 0.4
const LAYER_WORLD := 1
const LAYER_PLATFORM := 1 << 5

@export var hero: HeroData
## Follow Party.lead and switch when it changes.
@export var follow_party := true

var input: HeroInput = LocalInput.new()
var state := State.MOVE
var facing := 1
var hp := 100
var current_attack: AttackData

var _coyote := 0.0
var _jump_buffer := 0.0
var _jump_cut_done := true
var _buffered_attack: StringName = &""
var _hit_this_attack: Array = []
var _state_time := 0.0
var _invulnerable := 0.0
var _switch_cooldown := 0.0
var _drop_timer := 0.0
var _flash := 0.0
var _was_on_floor := true
var _land_time := 0.0
var _debug_rect := Rect2()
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
	if follow_party:
		Party.lead_changed.connect(_on_lead_changed)
		if Party.lead:
			hero = Party.lead
	Party.equipment_changed.connect(_refresh_equipment)
	Party.leveled_up.connect(_on_leveled_up)
	if hero:
		apply_hero(hero)


## Swap in another hero's look, stats and moves, keeping position and momentum.
func apply_hero(data: HeroData) -> void:
	hero = data
	var sheet := SpriteSheet.load_sheet(hero.sprite_sheet)
	if sheet:
		sheet.apply_to(sprite)
	var body := RectangleShape2D.new()
	body.size = hero.body_size
	body_shape.shape = body
	body_shape.position = Vector2(0, -hero.body_size.y / 2.0)
	var hurt := RectangleShape2D.new()
	hurt.size = hero.body_size + Vector2(6, 4)
	hurt_shape.shape = hurt
	hurt_shape.position = Vector2(0, -hurt.size.y / 2.0)
	hp = Party.get_hp(hero.id) if Party.get_hero(hero.id) else hero.max_hp
	_refresh_equipment()
	current_attack = null
	if state == State.ATTACK:
		state = State.MOVE
	_play(&"idle")
	hero_applied.emit(hero)


func _physics_process(delta: float) -> void:
	_state_time += delta
	_invulnerable = maxf(_invulnerable - delta, 0.0)
	_switch_cooldown = maxf(_switch_cooldown - delta, 0.0)
	_drop_timer = maxf(_drop_timer - delta, 0.0)
	_land_time = maxf(_land_time - delta, 0.0)
	collision_mask = LAYER_WORLD | (0 if _drop_timer > 0.0 else LAYER_PLATFORM)

	match state:
		State.MOVE:
			_state_move(delta)
		State.ATTACK:
			_state_attack(delta)
		State.HURT:
			_apply_gravity(delta)
			velocity.x = move_toward(velocity.x, 0.0, hero.ground_decel * 0.5 * delta)
			if _state_time >= _hurt_time:
				_enter(State.MOVE)
		State.KNOCKDOWN:
			_apply_gravity(delta)
			if is_on_floor():
				velocity.x = move_toward(velocity.x, 0.0, hero.ground_decel * delta)
				if _state_time > 0.7:
					_invulnerable = 0.5
					_enter(State.MOVE)
		State.DEAD:
			_apply_gravity(delta)
			velocity.x = move_toward(velocity.x, 0.0, hero.ground_decel * delta)

	move_and_slide()
	var on_floor := is_on_floor()
	if on_floor and not _was_on_floor and state == State.MOVE:
		_land_time = 0.08
	_was_on_floor = on_floor
	visual.scale.x = facing
	_update_flash(delta)
	input.end_frame()
	if Combat.debug_draw or _debug_rect.has_area():
		queue_redraw()


# --- Movement -----------------------------------------------------------

func _state_move(delta: float) -> void:
	var axis := input.move_axis()
	if absf(axis) > 0.2:
		facing = 1 if axis > 0.0 else -1
	var on_floor := is_on_floor()
	var target := axis * hero.run_speed * stats.speed_mult
	var accel := hero.ground_accel if on_floor else hero.air_accel
	if on_floor and absf(axis) < 0.2:
		accel = hero.ground_decel
	velocity.x = move_toward(velocity.x, target, accel * delta)

	_coyote = COYOTE_TIME if on_floor else maxf(_coyote - delta, 0.0)
	_jump_buffer = JUMP_BUFFER if input.just_pressed(&"jump") else maxf(_jump_buffer - delta, 0.0)
	if _jump_buffer > 0.0 and on_floor and input.is_held(&"move_down") and _on_platform():
		_drop_timer = 0.2
		_jump_buffer = 0.0
	elif _jump_buffer > 0.0 and _coyote > 0.0:
		velocity.y = -hero.jump_velocity
		_jump_buffer = 0.0
		_coyote = 0.0
		_jump_cut_done = false
	# Let go early for a short hop.
	if not _jump_cut_done and velocity.y < 0.0 and not input.is_held(&"jump"):
		velocity.y *= 0.45
		_jump_cut_done = true
	_apply_gravity(delta)

	if input.just_pressed(&"attack_light"):
		_try_attack(hero.ground_light if on_floor else hero.air_light)
		return
	if input.just_pressed(&"attack_heavy"):
		_try_attack(hero.ground_heavy if on_floor else hero.air_heavy)
		return
	if input.just_pressed(&"switch_hero") and _switch_cooldown <= 0.0 and follow_party:
		_switch_cooldown = SWITCH_COOLDOWN
		if Party.cycle_lead():
			GameFeel.spark(get_parent(), global_position + Vector2(0, -24), hero.accent, 24)

	if on_floor:
		if _land_time > 0.0:
			_play(&"land")
		elif absf(velocity.x) > 12.0:
			_play(&"run")
		else:
			_play(&"idle")
	elif velocity.y < -110.0:
		_play(&"rise")
	elif velocity.y < 110.0:
		_play(&"apex")
	else:
		_play(&"fall")


func _apply_gravity(delta: float) -> void:
	if is_on_floor() and velocity.y >= 0.0:
		return
	var g := hero.gravity
	if velocity.y > 0.0:
		g *= hero.fall_gravity_scale
	velocity.y = minf(velocity.y + g * delta, hero.max_fall_speed)


func _on_platform() -> bool:
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var other := col.get_collider() as CollisionObject2D
		if other and other.collision_layer & LAYER_PLATFORM and col.get_normal().y < -0.5:
			return true
	return false


# --- Attacks ------------------------------------------------------------

func _try_attack(move_id: StringName) -> void:
	var move := hero.get_move(move_id)
	if move:
		_start_attack(move)


func _start_attack(move: AttackData) -> void:
	current_attack = move
	_hit_this_attack.clear()
	_buffered_attack = &""
	_enter(State.ATTACK)
	var axis := input.move_axis()
	if absf(axis) > 0.2:
		facing = 1 if axis > 0.0 else -1
	if move.lunge > 0.0:
		velocity.x = move.lunge * facing
	elif is_on_floor():
		velocity.x *= 0.3
	_play(move.animation, true)


func _state_attack(delta: float) -> void:
	var move := current_attack
	if move.airborne:
		_apply_gravity(delta)
		velocity.x = move_toward(velocity.x, input.move_axis() * hero.run_speed * 0.6, hero.air_accel * 0.5 * delta)
		if is_on_floor() and _state_time > 0.05:
			_land_time = 0.08
			_enter(State.MOVE)
			return
	else:
		_apply_gravity(delta)
		velocity.x = move_toward(velocity.x, 0.0, hero.ground_decel * 0.6 * delta)

	if input.just_pressed(&"attack_light") and move.next_light != &"":
		_buffered_attack = move.next_light
	elif input.just_pressed(&"attack_heavy") and move.next_heavy != &"":
		_buffered_attack = move.next_heavy

	var frame := sprite.frame
	if frame >= move.active_start and frame <= move.active_end:
		_do_hits(move)
	else:
		_debug_rect = Rect2()

	if _buffered_attack != &"" and frame >= move.cancel_frame:
		var next := hero.get_move(_buffered_attack)
		if next:
			_start_attack(next)


func _do_hits(move: AttackData) -> void:
	var rect := Combat.hitbox_rect(move.hitbox, global_position, facing)
	_debug_rect = rect
	for box in Combat.query(get_world_2d(), rect, Combat.LAYER_ENEMY_HURTBOX, _hit_this_attack):
		_hit_this_attack.append(box)
		var hit := move.make_hit(facing, self)
		hit.damage += stats.attack
		if box.receive(hit):
			hit_landed.emit(box.get_parent(), hit)
			GameFeel.hitstop(hit.hitstop)
			GameFeel.shake(hit.shake)
			var at := rect.get_center().lerp(box.global_position + Vector2(0, -24), 0.5)
			var color := stats.element_color if stats.element_color.a > 0.0 else hero.accent
			GameFeel.spark(get_parent(), at, color, 8 + hit.damage / 2)
			if stats.lifesteal > 0.0:
				var heal := maxi(1, roundi(hit.damage * stats.lifesteal))
				hp = mini(hp + heal, Party.max_hp_of(hero.id))
				Party.set_hp(hero.id, hp)


# --- Taking hits --------------------------------------------------------

var _hurt_time := 0.3

func take_hit(hit: HitInfo) -> bool:
	if state == State.DEAD or _invulnerable > 0.0:
		return false
	var damage := maxi(1, hit.damage - stats.defense)
	hp = maxi(hp - damage, 0)
	Party.set_hp(hero.id, hp)
	_flash = 1.0
	velocity = hit.knockback
	if hit.facing != 0:
		facing = -hit.facing
	GameFeel.damage_number(get_parent(), global_position + Vector2(0, -56), damage, Color(1, 0.4, 0.35))
	if hp <= 0:
		_enter(State.DEAD)
		_play(&"knockdown", true)
		died.emit()
	elif hit.launches:
		velocity.y = minf(velocity.y, -220.0)
		_enter(State.KNOCKDOWN)
		_play(&"knockdown", true)
	else:
		_hurt_time = hit.hitstun
		_enter(State.HURT)
		_play(&"hurt", true)
	return true


func respawn(at: Vector2) -> void:
	global_position = at
	velocity = Vector2.ZERO
	Party.restore_hp()
	if hero:
		hp = Party.get_hp(hero.id)
	_invulnerable = 1.0
	_enter(State.MOVE)


# --- Helpers ------------------------------------------------------------

func _enter(new_state: State) -> void:
	state = new_state
	_state_time = 0.0
	if new_state != State.ATTACK:
		current_attack = null
		_debug_rect = Rect2()


func _play(anim: StringName, restart := false) -> void:
	if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(anim):
		return
	if restart or sprite.animation != anim:
		sprite.play(anim)
		if restart:
			sprite.frame = 0
			sprite.frame_progress = 0.0


func _on_animation_finished() -> void:
	if state == State.ATTACK:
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


func _on_leveled_up(hero_id: StringName, _level: int) -> void:
	if hero and hero_id == hero.id:
		_flash = 0.8
		GameFeel.spark(get_parent(), global_position + Vector2(0, -30), Color(1, 0.9, 0.5), 30)


func _on_lead_changed(data: HeroData) -> void:
	if data and data != hero:
		apply_hero(data)


func _update_flash(delta: float) -> void:
	_flash = maxf(_flash - delta * 6.0, 0.0)
	var blink := _invulnerable > 0.0 and int(_invulnerable * 20.0) % 2 == 0
	(sprite.material as ShaderMaterial).set_shader_parameter(&"flash", _flash)
	sprite.modulate.a = 0.4 if blink else 1.0


func _draw() -> void:
	if Combat.debug_draw:
		draw_rect(Rect2(body_shape.position - hero.body_size / 2.0, hero.body_size), Color(0.3, 0.6, 1.0, 0.5), false)
		if _debug_rect.has_area():
			draw_rect(Rect2(_debug_rect.position - global_position, _debug_rect.size), Color(1, 0.2, 0.2, 0.5))
