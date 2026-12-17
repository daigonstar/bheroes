class_name Trooper
extends CharacterBody2D
## Archon Syndicate trooper. With passive on, it's a training dummy: it never
## moves or attacks and heals back up when left alone.

signal defeated(enemy: Trooper)

enum State { IDLE, CHASE, WINDUP, ATTACK, HURT, LAUNCHED, DOWN, DEAD }

const FLASH_SHADER := preload("res://shaders/hit_flash.gdshader")
const PICKUP_SCENE := preload("res://scenes/items/item_pickup.tscn")

@export var passive := false
@export var max_hp := 60
@export_file("*.json") var sprite_sheet := "res://assets/enemies/trooper/anims.json"
@export var walk_speed := 55.0
@export var sight_range := 220.0
@export var attack_range := 40.0
@export var attack_cooldown := 1.2
@export var windup_time := 0.35
## Seconds before a beaten trooper comes back. Negative: it stays down.
@export var respawn_time := 3.0
@export var attack: AttackData
@export var tint := Color.WHITE
## Item dropped the first time this enemy is beaten (empty for none).
@export var drop_item: StringName = &""
@export var xp_reward := 25

var state := State.IDLE
var facing := -1
var hp := 60
var _state_time := 0.0
var _cooldown := 0.5
var _since_hit := 99.0
var _flash := 0.0
var _hit_this_attack: Array = []
var _hurt_time := 0.3
var _spawn := Vector2.ZERO
var _debug_rect := Rect2()

@onready var visual: Node2D = $Visual
@onready var sprite: AnimatedSprite2D = $Visual/Sprite
@onready var hurtbox: Hurtbox = $Hurtbox


func _ready() -> void:
	add_to_group(&"enemy")
	hp = max_hp
	_spawn = global_position
	var sheet := SpriteSheet.load_sheet(sprite_sheet)
	if sheet:
		sheet.apply_to(sprite)
	var mat := ShaderMaterial.new()
	mat.shader = FLASH_SHADER
	sprite.material = mat
	sprite.self_modulate = tint
	sprite.play(&"idle")


func _physics_process(delta: float) -> void:
	_state_time += delta
	_since_hit += delta
	_cooldown = maxf(_cooldown - delta, 0.0)
	if not is_on_floor():
		velocity.y = minf(velocity.y + 1000.0 * delta, 520.0)

	match state:
		State.IDLE, State.CHASE:
			_think(delta)
		State.WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
			_flash = 0.35 if int(_state_time * 16.0) % 2 == 0 else 0.0
			if _state_time >= windup_time:
				_enter(State.ATTACK)
				_hit_this_attack.clear()
				sprite.play(&"attack")
				sprite.frame = 1
		State.ATTACK:
			velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
			if sprite.frame >= attack.active_start and sprite.frame <= attack.active_end:
				_do_hits()
			else:
				_debug_rect = Rect2()
			if _state_time > 0.5:
				_cooldown = attack_cooldown
				_enter(State.IDLE)
		State.HURT:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if _state_time >= _hurt_time:
				_enter(State.IDLE)
		State.LAUNCHED:
			_play(&"launched")
			if is_on_floor() and _state_time > 0.1:
				_enter(State.DOWN)
				GameFeel.shake(1.0)
		State.DOWN:
			_play(&"ko")
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if _state_time > 0.8:
				_enter(State.IDLE)
		State.DEAD:
			_play(&"ko")
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			sprite.modulate.a = clampf(1.5 - _state_time, 0.0, 1.0) if not passive else 1.0
			if not passive and respawn_time < 0.0:
				if _state_time >= 1.5:
					queue_free()
			elif _state_time >= (1.5 if passive else respawn_time):
				_revive()

	if passive and state == State.IDLE and _since_hit > 1.5 and hp < max_hp:
		hp = max_hp
	move_and_slide()
	visual.scale.x = facing
	_flash = maxf(_flash - delta * 5.0, 0.0) if state != State.WINDUP else _flash
	(sprite.material as ShaderMaterial).set_shader_parameter(&"flash", _flash)
	if Combat.debug_draw or _debug_rect.has_area():
		queue_redraw()


func _think(delta: float) -> void:
	var target := _find_target()
	if passive or target == null:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		return
	var to := target.global_position - global_position
	facing = 1 if to.x > 0.0 else -1
	if absf(to.x) <= attack_range and absf(to.y) < 30.0:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		if _cooldown <= 0.0:
			_enter(State.WINDUP)
			sprite.play(&"attack")
			sprite.pause()
			sprite.frame = 0
	elif absf(to.x) < sight_range and absf(to.y) < 90.0:
		state = State.CHASE
		velocity.x = move_toward(velocity.x, walk_speed * facing, 600.0 * delta)
		_play(&"walk")
	else:
		state = State.IDLE
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")


func _find_target() -> Node2D:
	for h in get_tree().get_nodes_in_group(&"hero"):
		if h is HeroController and h.state != HeroController.State.DEAD:
			return h
	return null


func _do_hits() -> void:
	var rect := Combat.hitbox_rect(attack.hitbox, global_position, facing)
	_debug_rect = rect
	for box in Combat.query(get_world_2d(), rect, Combat.LAYER_HERO_HURTBOX, _hit_this_attack):
		_hit_this_attack.append(box)
		var hit := attack.make_hit(facing, self)
		if box.receive(hit):
			GameFeel.hitstop(hit.hitstop)
			GameFeel.shake(hit.shake)
			GameFeel.spark(get_parent(), rect.get_center(), Color(0.4, 0.9, 1.0), 10)


func take_hit(hit: HitInfo) -> bool:
	if state == State.DEAD:
		return false
	hp = maxi(hp - hit.damage, 0)
	_since_hit = 0.0
	_flash = 1.0
	facing = -hit.facing
	velocity = hit.knockback
	GameFeel.damage_number(get_parent(), global_position + Vector2(randf_range(-6, 6), -64), hit.damage)
	if hp <= 0:
		velocity.y = minf(velocity.y, -200.0)
		_enter(State.DEAD)
		defeated.emit(self)
		_drop()
		if not passive:
			Party.gain_xp(xp_reward)
	elif hit.launches or state in [State.LAUNCHED, State.DOWN]:
		velocity.y = minf(velocity.y, -200.0)
		_enter(State.LAUNCHED)
	else:
		_hurt_time = hit.hitstun
		_enter(State.HURT)
		_play(&"hurt", true)
	return true


## Knocked off balance by a parry: no attack for a moment.
func stagger(time: float) -> void:
	if state == State.DEAD:
		return
	_hurt_time = time
	_cooldown = maxf(_cooldown, attack_cooldown)
	_flash = 0.6
	_enter(State.HURT)
	_play(&"hurt", true)


func _drop() -> void:
	if drop_item == &"" or Party.owned.has(drop_item):
		return
	var pickup := PICKUP_SCENE.instantiate() as ItemPickup
	pickup.item_id = drop_item
	pickup.position = position
	get_parent().add_child.call_deferred(pickup)
	drop_item = &""


func _revive() -> void:
	hp = max_hp
	sprite.modulate.a = 1.0
	if not passive:
		global_position = _spawn
		velocity = Vector2.ZERO
	_cooldown = 1.0
	_enter(State.IDLE)


func _enter(new_state: State) -> void:
	state = new_state
	_state_time = 0.0
	if new_state != State.ATTACK:
		_debug_rect = Rect2()


func _play(anim: StringName, restart := false) -> void:
	if restart or sprite.animation != anim or not sprite.is_playing():
		sprite.play(anim)
		if restart:
			sprite.frame = 0


func _draw() -> void:
	if Combat.debug_draw and _debug_rect.has_area():
		draw_rect(Rect2(_debug_rect.position - global_position, _debug_rect.size), Color(0.2, 0.8, 1, 0.5))
