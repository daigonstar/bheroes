class_name Enemy
extends CharacterBody2D
## Shared enemy body: health, the Phase-Weave Aegis, hit reactions, drops and
## timed moves. A subclass decides what to do in _think() and calls
## start_move(); the base runs the move's windup, active and recovery.
##
## Aegis: a hexagonal field that soaks frontal hits (or every hit when
## aegis_front_only is off). Ordinary hits wear it down; a hit with
## breaks_aegis (heavies, Flame Dash, supers) shatters it at once. A broken
## Aegis staggers its owner, then comes back after aegis_regen seconds.

signal defeated(enemy: Node)
signal aegis_broken(enemy: Node)

enum State { IDLE, CHASE, WINDUP, ATTACK, RECOVER, HURT, STAGGER, LAUNCHED, DOWN, DEAD }

const FLASH_SHADER := preload("res://shaders/hit_flash.gdshader")
const PICKUP_SCENE_PATH := "res://scenes/items/item_pickup.tscn"
const GRAVITY := 1000.0
## A body that has been hit drops faster than one that jumps, so it's thrown and
## slammed instead of drifting. THROW speeds up the launch to match: it goes as
## high and as far as the attack's knockback says, in four fifths of the time.
const BODY_GRAVITY := 1600.0
const BODY_FALL := 700.0
const THROW := 1.265  # square root of BODY_GRAVITY / GRAVITY
## A hit on the ground shoves hard and stops short, over the same distance as a
## push of the attack's knockback that slows down at 600.
const SHOVE_STOP := 1700.0
const SHOVE := 1.683  # square root of SHOVE_STOP / 600
## A thrown body moving at least this fast sideways splats on walls and bowls
## others over.
const SPLAT_SPEED := 130.0
## The least a killing blow freezes the action.
const KILL_STOP := 0.12
const AEGIS_COLOR := Color(0.35, 0.95, 1.0)
const UNBLOCKABLE_COLOR := Color(1.0, 0.25, 0.2)
## With Astral Sight, a hit while an enemy is winding up does this much more.
const STAR_DAMAGE := 1.3
## Attackers closer than this (px, sideways) count as straight above.
const AEGIS_DEAD_ZONE := 6.0
## Animations whose feet keep pace with the ground (SpriteSheet.keep_step).
const STEPS: Array[StringName] = [&"walk", &"run"]
## Animations a placeholder sheet may lack, and what to play instead.
const FALLBACK := {
	&"stagger": &"hurt", &"guard": &"block", &"run": &"walk", &"shoot": &"attack",
	&"get_up": &"idle", &"down": &"ko", &"launched": &"hurt", &"ko": &"hurt",
	&"hover": &"idle", &"walk": &"idle", &"block": &"idle", &"idle": &"hover",
}

@export var display_name := "Enemy"
@export var max_hp := 60
@export_file("*.json") var sprite_sheet := ""
@export var tint := Color.WHITE
## Training dummy: never moves or attacks, heals when left alone.
@export var passive := false
@export var walk_speed := 55.0
@export var sight_range := 220.0
## Seconds before a beaten enemy comes back. Negative: it stays down.
@export var respawn_time := -1.0
## Item dropped the first time this enemy is beaten (empty for none).
@export var drop_item: StringName = &""
## Credits (hub shop money) added to the party when this enemy is beaten.
@export var credit_reward := 5
## Scales every healing-item drop chance. Bosses and tough enemies can raise it.
@export var supply_drop_mult := 1.0
@export var xp_reward := 25
## Crafting material this enemy can drop, by id (data/materials/). Left empty, an
## enemy with an Aegis drops Aegis Glass and any other drops none.
@export var salvage: StringName = &""
## Chance (0 to 1) that it does.
@export_range(0.0, 1.0) var salvage_chance := 0.35
## Heavy enemies don't flinch from ordinary hits and can't be launched.
@export var heavy := false
@export var uses_gravity := true
@export_group("Aegis")
@export var aegis_max := 0
@export var aegis_front_only := true
@export var aegis_regen := 4.0
@export var aegis_break_stagger := 1.4
## Extra damage taken while staggered by a broken Aegis.
@export var stagger_damage_scale := 1.3

var state := State.IDLE
var facing := -1
var hp := 60
var current_move: EnemyMove
var aegis_hp := 0
## Subclasses lower this while the field is switched off (attacking, asleep).
var aegis_raised := true
## Set by the level, e.g. while a boss cutscene plays.
var frozen := false

var _state_time := 0.0
var _cooldown := 0.5
var _since_hit := 99.0
var _flash := 0.0
var _flash_color := Color.WHITE
var _blocked := false  ## walked into something solid on the last tick
var _hurt_time := 0.3
var _stagger_time := 1.0
var _aegis_down := 0.0
var _aegis_glow := 0.0
var _hit_this_move: Array = []
## The swing going on now has hit (or been blocked by) somebody.
var _landed := false
var _spawn := Vector2.ZERO
var _debug_rect := Rect2()
var _fly_speed := 0.0  ## sideways, while thrown: last tick's
var _by_hero := false  ## thrown by a hero, so splats and pile-ups may stop time
var _bowled: Array[Enemy] = []  ## who this body has knocked over on this flight
var _ward_power := -1.0  ## looked up on the first hit
var _mark_time := 0.0  ## Kuro's mark: next backstab/ambush pops it
var _static_time := 0.0  ## Volt's static charge: heavy/arc_slam detonates it

@onready var visual: Node2D = $Visual
@onready var sprite: AnimatedSprite2D = $Visual/Sprite
@onready var hurtbox: Hurtbox = $Hurtbox


func _ready() -> void:
	add_to_group(&"enemy")
	hp = max_hp
	aegis_hp = aegis_max
	_spawn = global_position
	if sprite_sheet != "":
		var sheet := SpriteSheet.load_sheet(sprite_sheet)
		if sheet:
			sheet.apply_to(sprite)
	var mat := ShaderMaterial.new()
	mat.shader = FLASH_SHADER
	sprite.material = mat
	sprite.self_modulate = tint
	_play(&"idle")


## Moves the enemy and updates its remembered home spot (used on returning visits).
func relocate(pos: Vector2) -> void:
	global_position = pos
	_spawn = pos


func _physics_process(delta: float) -> void:
	_state_time += delta
	_since_hit += delta
	_cooldown = maxf(_cooldown - delta, 0.0)
	_aegis_glow = maxf(_aegis_glow - delta * 3.0, 0.0)
	if state == State.DEAD:
		_mark_time = 0.0
		_static_time = 0.0
	else:
		_mark_time = maxf(_mark_time - delta, 0.0)
		_static_time = maxf(_static_time - delta, 0.0)
	if aegis_max > 0 and aegis_hp <= 0:
		_aegis_down += delta
		if _aegis_down >= aegis_regen and state != State.STAGGER:
			aegis_hp = aegis_max
			_aegis_glow = 1.0
	if uses_gravity and not is_on_floor():
		if state in [State.HURT, State.LAUNCHED, State.DEAD]:
			velocity.y = minf(velocity.y + BODY_GRAVITY * delta, BODY_FALL)
		else:
			velocity.y = minf(velocity.y + GRAVITY * delta, 520.0)

	if frozen:
		velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
		if state in [State.IDLE, State.CHASE]:
			_play(&"idle")
	else:
		_run_state(delta)

	if passive and state == State.IDLE and _since_hit > 1.5 and hp < max_hp:
		hp = max_hp
	_move()
	if sprite.animation in STEPS:
		SpriteSheet.keep_step(sprite, velocity.x, sprite.speed_scale)
	visual.scale.x = facing
	if state != State.WINDUP:
		# By the tick, not by delta, which is next to nothing in a hit-stop: a blink of
		# white, then the freeze shows who was hit.
		_flash = maxf(_flash - 9.0 / Engine.physics_ticks_per_second, 0.0)
	var mat := sprite.material as ShaderMaterial
	mat.set_shader_parameter(&"flash", _flash)
	mat.set_shader_parameter(&"flash_color", _flash_color)
	queue_redraw()


## Move, and note whether something solid stopped it, so it doesn't walk on the spot.
func _move() -> void:
	var going := velocity.x
	move_and_slide()
	_blocked = is_on_wall() and going * get_wall_normal().x < 0.0


func _run_state(delta: float) -> void:
	match state:
		State.IDLE, State.CHASE:
			_think(delta)
		State.WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
			_flash_color = UNBLOCKABLE_COLOR if current_move.unblockable else Color.WHITE
			_flash = (0.6 if current_move.unblockable else 0.35) if int(_state_time * 16.0) % 2 == 0 else 0.0
			_windup_tick(current_move, delta)
			if _state_time >= current_move.windup:
				_flash = 0.0
				_enter(State.ATTACK)
				_hit_this_move.clear()
				_landed = false
				_play(current_move.anim, true)
				if sprite.sprite_frames and sprite.sprite_frames.get_frame_count(sprite.animation) > 1 \
						and not _has_anim(StringName(String(current_move.anim) + "_windup")):
					sprite.frame = 1
				if current_move.lunge != 0.0:
					velocity.x = current_move.lunge * facing
				if current_move.hitbox.has_area():
					AttackFx.swing(get_parent(), Combat.hitbox_rect(current_move.hitbox, global_position, facing), facing,
						move_color(current_move), current_move.armour or current_move.launches or current_move.unblockable)
				_move_started(current_move)
		State.ATTACK:
			if current_move.lunge == 0.0:
				velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
			if current_move.hitbox.has_area():
				_do_hits(current_move)
				if state != State.ATTACK or current_move == null:
					return  # parried: the swing is over
			_active_tick(current_move, delta)
			if state == State.ATTACK and _state_time >= current_move.active:  # the move may have ended itself
				_debug_rect = Rect2()
				_enter(State.RECOVER)
				_move_ended(current_move)
		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if _state_time >= current_move.recovery:
				_cooldown = current_move.cooldown
				current_move = null
				_enter(State.IDLE)
		State.HURT:
			velocity.x = move_toward(velocity.x, 0.0, SHOVE_STOP * delta)
			if _state_time >= _hurt_time:
				_enter(State.IDLE)
				_recovered()
		State.STAGGER:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			_play(&"stagger")
			visual.position.x = sin(_state_time * 50.0) * 1.5 if _state_time < 0.3 else 0.0
			if _state_time >= _stagger_time:
				visual.position.x = 0.0
				_enter(State.IDLE)
				_recovered()
		State.LAUNCHED:
			_play(&"launched")
			_fly_through()
			if is_on_floor() and _state_time > 0.1:
				_enter(State.DOWN)
				_hit_the_floor()
		State.DOWN:
			_play(&"ko")
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if _state_time > 0.8:
				_enter(State.IDLE)
				_recovered()
		State.DEAD:
			_play(&"ko")
			if is_on_floor():
				if absf(_fly_speed) > 0.0 and _state_time > 0.1:
					_fly_speed = 0.0
					_hit_the_floor()
				velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			else:
				_fly_through()
			_dead_tick(delta)


# --- Hooks for subclasses ------------------------------------------------

## Decide what to do while idle or chasing.
func _think(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	_play(&"idle")


func _windup_tick(_move: EnemyMove, _delta: float) -> void:
	pass


## Called once when a move's active part starts (fire projectiles here).
func _move_started(_move: EnemyMove) -> void:
	pass


func _active_tick(_move: EnemyMove, _delta: float) -> void:
	pass


func _move_ended(_move: EnemyMove) -> void:
	pass


## Back on its feet after a hit, a stagger or a knockdown.
func _recovered() -> void:
	pass


func _dead_tick(_delta: float) -> void:
	sprite.modulate.a = clampf(1.5 - _state_time, 0.0, 1.0) if not passive else 1.0
	if not passive and respawn_time < 0.0:
		if _state_time >= 1.5:
			queue_free()
	elif _state_time >= (1.5 if passive else respawn_time):
		_revive()


# --- Moves ---------------------------------------------------------------

func start_move(move: EnemyMove) -> void:
	current_move = move
	_enter(State.WINDUP)
	Sfx.play_at(&"enemy_windup", global_position)
	var windup_anim := StringName(String(move.anim) + "_windup")
	if _has_anim(windup_anim):
		_play(windup_anim, true)
	else:
		_play(move.anim, true)
		sprite.pause()
		sprite.frame = 0


func is_busy() -> bool:
	return state in [State.WINDUP, State.ATTACK, State.RECOVER]


func _do_hits(move: EnemyMove) -> void:
	var rect := Combat.hitbox_rect(move.hitbox, global_position, facing)
	_debug_rect = rect
	for box in Combat.query(get_world_2d(), rect, Combat.LAYER_HERO_HURTBOX, _hit_this_move):
		_hit_this_move.append(box)
		var hit := move.make_hit(facing, self)
		if box.receive(hit):
			_landed = true
			GameFeel.hitstop(hit.hitstop)
			GameFeel.shake(hit.shake)
			AttackFx.impact(get_parent(), rect.get_center().lerp(box.global_position + Vector2(0, -24), 0.5), move_color(move), float(hit.damage), facing)


## Colour of an enemy's attack effects: red for grabs and other unblockable
## moves, Archon cyan otherwise. Override for enemies with their own colour.
func move_color(move: EnemyMove) -> Color:
	return Color(1, 0.4, 0.3) if move.unblockable else Color(0.4, 0.9, 1.0)


func find_target() -> Node2D:
	var best: Node2D = null
	for h in get_tree().get_nodes_in_group(&"hero"):
		if h is HeroController and h.state != HeroController.State.DEAD:
			if best == null or global_position.distance_to(h.global_position) < global_position.distance_to(best.global_position):
				best = h
	return best


func face(target: Node2D) -> void:
	if target:
		facing = 1 if target.global_position.x > global_position.x else -1


# --- Taking hits ---------------------------------------------------------

func aegis_up() -> bool:
	return aegis_max > 0 and aegis_hp > 0 and aegis_raised and state != State.DEAD


## Whether a hit lands on the Aegis wall's side. Decided by where the attacker
## is, not which way they face, so a hero who jumps over the wall and swings
## down on the enemy's back gets through even while still facing forward.
## Only when the attacker is right on top of the enemy (or unknown) does the
## swing's direction decide.
func hit_from_front(hit: HitInfo) -> bool:
	if hit.source and is_instance_valid(hit.source):
		var dx := hit.source.global_position.x - global_position.x
		if absf(dx) > AEGIS_DEAD_ZONE:
			return signf(dx) == float(facing)
	return hit.facing == 0 or hit.facing == -facing


func take_hit(hit: HitInfo) -> bool:
	if state == State.DEAD:
		return false
	_since_hit = 0.0
	if aegis_up() and (not aegis_front_only or hit_from_front(hit)):
		if hit.breaks_aegis:
			break_aegis()
		else:
			aegis_hp = maxi(aegis_hp - hit.damage, 0)
			_aegis_glow = 1.0
			if aegis_hp > 0:
				Sfx.play_at(&"enemy_block", global_position)
			velocity.x = hit.knockback.x * 0.25
			AttackFx.guard_impact(get_parent(), global_position + Vector2(facing * 14, -32), AEGIS_COLOR, float(hit.damage))
			if aegis_hp <= 0:
				break_aegis()
			return true
	var damage := hit.damage
	if state == State.STAGGER:
		damage = roundi(damage * stagger_damage_scale)
	elif star_shows():
		damage = roundi(damage * STAR_DAMAGE)
		GameFeel.spark(get_parent(), global_position + _star_point(), AstralSight.STAR, 12)
	hp = maxi(hp - damage, 0)
	_flash = 1.0
	_flash_color = Color.WHITE
	GameFeel.damage_number(get_parent(), global_position + Vector2(randf_range(-6, 6), -_top_y() - 8), damage, Color.WHITE,
		"crit" if hit.crit or hit.is_super or hit.note != "" else "", _hit_note(hit))
	play_hit_sound(hit)
	GameFeel.jolt(sprite, 3.0 if hit.launches or hit.breaks_aegis else 2.0, _kill_stop(hit) if hp <= 0 else hit.hitstop)
	if hp <= 0:
		_die(hit)
		return true
	_on_damaged(hit)
	var armoured := is_busy() and state != State.RECOVER and current_move != null and current_move.armour
	if state == State.STAGGER:
		if hit.launches and not heavy:
			_launch(hit)
	elif armoured or (heavy and not hit.breaks_aegis and not hit.launches):
		pass  # shrugs it off
	elif hit.launches and not heavy:
		_launch(hit)
	else:
		facing = -hit.facing if hit.facing != 0 else facing
		velocity = hit.knockback * (0.4 if heavy else 1.0) * Vector2(SHOVE, THROW)
		_hurt_time = hit.hitstun * (0.6 if heavy else 1.0)
		current_move = null
		_debug_rect = Rect2()
		_enter(State.HURT)
		_play(&"hurt", true)
	return true


## The word that goes over a damage number.
func _hit_note(hit: HitInfo) -> String:
	if hit.note != "":
		return hit.note
	if hit.is_super:
		return "SUPER"
	if hit.backstab:
		return "BACKSTAB"
	return "CRITICAL" if hit.crit else ""


## The smack of a hit that got through: the weapon's impact, then the body.
static func play_hit_sound(hit: HitInfo, at := Vector2.INF) -> void:
	var heavy := hit.breaks_aegis or hit.launches or hit.damage >= 20
	if at == Vector2.INF:
		Sfx.play(&"hit_heavy" if heavy else &"hit_light")
		Sfx.play(&"enemy_hit", -2.0)
		if heavy:
			Sfx.play(&"hit_thump")
	else:
		Sfx.play_at(&"hit_heavy" if heavy else &"hit_light", at)
		Sfx.play_at(&"enemy_hit", at, -2.0)
		if heavy:
			Sfx.play_at(&"hit_thump", at)


## Hit landed (not blocked) and the enemy is still standing.
func _on_damaged(_hit: HitInfo) -> void:
	pass


func break_aegis() -> void:
	if aegis_max <= 0:
		return
	aegis_hp = 0
	_aegis_down = 0.0
	_aegis_glow = 1.0
	Sfx.play_at(&"aegis_break", global_position)
	AttackFx.impact(get_parent(), global_position + Vector2(facing * 12, -_top_y() * 0.6), AEGIS_COLOR, 30.0)
	GameFeel.shake(2.5)
	GameFeel.hitstop(0.1)
	aegis_broken.emit(self)
	stagger(aegis_break_stagger)


## Knocked off balance (a parry, a broken Aegis): no attacks for a while.
func stagger(time: float) -> void:
	if state == State.DEAD:
		return
	_stagger_time = time
	_cooldown = maxf(_cooldown, 0.6)
	_flash = 0.6
	current_move = null
	_debug_rect = Rect2()
	_enter(State.STAGGER)
	_play(&"stagger", true)


func _launch(hit: HitInfo) -> void:
	facing = -hit.facing if hit.facing != 0 else facing
	_send_flying(hit)
	current_move = null
	_debug_rect = Rect2()
	_enter(State.LAUNCHED)


## How long a killing blow holds. Only a hero's: when a scene or a trap finishes
## an enemy off, time runs on.
func _kill_stop(hit: HitInfo) -> float:
	return maxf(hit.hitstop, KILL_STOP) if is_instance_valid(hit.source) and hit.source is HeroController else 0.0


## Send the body flying the way the blow went.
func _send_flying(hit: HitInfo) -> void:
	velocity = Vector2(hit.knockback.x, minf(hit.knockback.y, -200.0)) * THROW
	_by_hero = is_instance_valid(hit.source) and hit.source is HeroController
	_fly_speed = 0.0
	_bowled.clear()


## In the air after a throw: a wall stops the body with a crack, and anyone
## light enough who's in the way goes down with it.
func _fly_through() -> void:
	if is_on_wall() and absf(_fly_speed) >= SPLAT_SPEED:
		var side := signf(_fly_speed)
		_fly_speed = 0.0
		velocity.x = -side * 45.0
		_flash = 0.7
		_flash_color = Color.WHITE
		Sfx.play_at(&"slam", global_position)
		if _by_hero:
			GameFeel.hitstop(0.06)
		GameFeel.shake(2.4)
		GameFeel.jolt(sprite, 3.0, 0.06)
		AttackFx.impact(get_parent(), global_position + Vector2(side * 10.0, -_top_y() * 0.5), Color(0.85, 0.85, 0.95), 18.0, -int(side))
		return
	_fly_speed = velocity.x
	if absf(velocity.x) < SPLAT_SPEED:
		return
	for node in get_tree().get_nodes_in_group(&"enemy"):
		var other := node as Enemy
		if other == null or other == self or _bowled.has(other) or not other.can_be_bowled():
			continue
		var gap := other.global_position - global_position
		if absf(gap.x) < 22.0 and absf(gap.y) < 40.0:
			_bowled.append(other)
			other.bowled_over(signf(velocity.x))
			if _by_hero:
				GameFeel.hitstop(0.05)
			velocity.x *= 0.7


## Landing on your back: dust both ways and a thud.
func _hit_the_floor() -> void:
	Sfx.play_at(&"land_hard", global_position)
	GameFeel.shake(1.2)
	GameFeel.kick_dust(get_parent(), position + Vector2(-6, -1), 1, 6)
	GameFeel.kick_dust(get_parent(), position + Vector2(6, -1), -1, 6)


## Whether somebody thrown into this enemy knocks it off its feet.
func can_be_bowled() -> bool:
	return not heavy and not passive and not frozen and can_process() and not aegis_up() \
		and state in [State.IDLE, State.CHASE, State.WINDUP, State.ATTACK, State.RECOVER] \
		and not (is_busy() and current_move != null and current_move.armour)


## Hit by a flying body: no damage, but whatever it was doing is over.
func bowled_over(direction: float) -> void:
	facing = -int(direction)
	velocity = Vector2(direction * 120.0 * SHOVE, -90.0 * THROW)
	_hurt_time = 0.45
	current_move = null
	_flash = 0.7
	_flash_color = Color.WHITE
	_enter(State.HURT)
	_play(&"hurt", true)
	Sfx.play_at(&"enemy_hit", global_position)
	GameFeel.jolt(sprite, 2.0, 0.05)
	AttackFx.impact(get_parent(), global_position + Vector2(-direction * 8.0, -_top_y() * 0.55), Color(0.9, 0.9, 1.0), 10.0, int(direction))


func _die(hit: HitInfo) -> void:
	_send_flying(hit)
	current_move = null
	_debug_rect = Rect2()
	_enter(State.DEAD)
	GameFeel.hitstop(_kill_stop(hit))
	Sfx.play_at(&"enemy_death", global_position)
	defeated.emit(self)
	_drop()
	if not passive:
		var mission := MissionData.around(get_parent())
		Party.gain_kill_xp(xp_reward, mission.hero_level if mission else 0)
		Party.add_credits(credit_reward)
		_drop_supply()
		_drop_salvage()


func _make_pickup(id: StringName, at: Vector2) -> Node2D:
	# Loaded lazily to avoid a compile-time cycle with ItemPickup -> CinderWard -> BossBody -> Enemy.
	var pickup := (load(PICKUP_SCENE_PATH) as PackedScene).instantiate() as Node2D
	pickup.set(&"item_id", id)
	pickup.position = at
	return pickup


func _drop() -> void:
	if drop_item == &"" or Party.owned.has(drop_item):
		return
	var pickup := _make_pickup(drop_item, position)
	pickup.add_to_group(&"dropped_item")
	_place_drop.call_deferred(pickup, get_parent())
	drop_item = &""


func _place_drop(pickup: ItemPickup, parent: Node) -> void:
	parent.add_child(pickup)
	if not pickup.is_queued_for_deletion():
		pickup.drop_to_floor()


## Maybe leave a healing item behind. Each consumable has its own drop_weight
## (a chance from 0 to 1); the first one that rolls true drops.
func _drop_supply() -> void:
	for id in Party.consumables:
		var cons: ConsumableData = Party.consumables[id]
		if cons.drop_weight > 0.0 and randf() < cons.drop_weight * supply_drop_mult:
			var pickup := _make_pickup(id, position)
			_place_drop.call_deferred(pickup, get_parent())
			return


func _revive() -> void:
	hp = max_hp
	aegis_hp = aegis_max
	sprite.modulate.a = 1.0
	if not passive:
		global_position = _spawn
		velocity = Vector2.ZERO
	_cooldown = 1.0
	_enter(State.IDLE)


# --- Helpers -------------------------------------------------------------

func _enter(new_state: State) -> void:
	state = new_state
	_state_time = 0.0
	if new_state != State.ATTACK:
		_debug_rect = Rect2()


func _has_anim(anim: StringName) -> bool:
	return sprite.sprite_frames != null and sprite.sprite_frames.has_animation(anim)


func _resolve(anim: StringName) -> StringName:
	var a := anim
	for i in 4:
		if _has_anim(a):
			return a
		if FALLBACK.has(a):
			a = FALLBACK[a]
		elif _has_anim(&"attack") and a != &"idle":
			a = &"attack"
		else:
			a = &"idle"
	var names := sprite.sprite_frames.get_animation_names()
	return StringName(names[0]) if names.size() > 0 else a


func _play(anim: StringName, restart := false) -> void:
	if sprite.sprite_frames == null:
		return
	var a := _resolve(anim)
	if _blocked and a in STEPS:
		a = _resolve(&"idle")
	var frames := sprite.sprite_frames
	if not restart and sprite.animation == a and not sprite.is_playing() \
			and not frames.get_animation_loop(a) and sprite.frame == frames.get_frame_count(a) - 1:
		return  # played through once: hold the last frame
	if restart or sprite.animation != a or not sprite.is_playing():
		if sprite.animation in STEPS and sprite.animation != a:
			sprite.speed_scale = 1.0  # it was going at the pace of their feet
		sprite.play(a)
		if restart:
			sprite.frame = 0


## How many times its written damage this enemy's hits do here: the Enemy Power
## of the mission whose stage it stands in (data/missions/). Bosses set their own.
func ward_power() -> float:
	if _ward_power < 0.0:
		var mission := MissionData.around(get_parent())
		_ward_power = mission.enemy_power if mission else 1.0
	return _ward_power


## How tall the enemy stands, for effects and the Aegis drawing.
func _top_y() -> float:
	var shape := $Hurtbox/Shape as CollisionShape2D
	if shape and shape.shape is RectangleShape2D:
		return -shape.position.y + (shape.shape as RectangleShape2D).size.y / 2.0
	return 56.0


func apply_mark(duration := 4.0) -> void:
	if state != State.DEAD:
		_mark_time = maxf(_mark_time, duration)


func is_marked() -> bool:
	return _mark_time > 0.0 and state != State.DEAD


func consume_mark() -> bool:
	if not is_marked():
		return false
	_mark_time = 0.0
	return true


func apply_static(duration := 5.0) -> void:
	if state != State.DEAD:
		_static_time = maxf(_static_time, duration)


func is_static() -> bool:
	return _static_time > 0.0 and state != State.DEAD


func consume_static() -> bool:
	if not is_static():
		return false
	_static_time = 0.0
	return true


func _draw() -> void:
	if aegis_max > 0 and state != State.DEAD and (aegis_up() or _aegis_glow > 0.0):
		_draw_aegis()
	if star_shows():
		AstralSight.draw_star(self, _star_point(), 7.0 + 2.0 * sin(_state_time * 20.0))
	if is_marked():
		var p := Vector2(0, -_top_y() - 10.0)
		var r := 5.0 + 1.0 * sin(_state_time * 14.0)
		var pts := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0), p + Vector2(0, -r)])
		draw_polyline(pts, Color(0.96, 0.25, 0.37, 0.95), 1.5)
	if is_static():
		var c := Vector2(0, -_top_y() * 0.55)
		var rad := 16.0 + 2.0 * sin(_state_time * 18.0)
		draw_arc(c, rad, 0.0, TAU, 16, Color(0.22, 0.86, 1.0, 0.75), 1.5)
	if Combat.debug_draw and _debug_rect.has_area():
		draw_rect(Rect2(_debug_rect.position - global_position, _debug_rect.size), Color(0.2, 0.8, 1, 0.5))


## The weak point Astral Sight shows: open for as long as the enemy winds up.
func star_shows() -> bool:
	return state == State.WINDUP and AstralSight.awake()


func _star_point() -> Vector2:
	return Vector2(0, -_top_y() * 0.62)


## A hexagonal Phase-Weave field: a curved wall in front, or a full shell.
func _draw_aegis() -> void:
	var h := _top_y()
	var strength := float(aegis_hp) / float(maxi(aegis_max, 1))
	var a := 0.18 + 0.12 * strength + 0.5 * _aegis_glow
	var col := Color(AEGIS_COLOR, a)
	var fill := Color(AEGIS_COLOR, a * 0.25)
	if not aegis_up():
		col = Color(1, 1, 1, _aegis_glow * 0.8)  # shards as it breaks
		fill = Color(0, 0, 0, 0)
	var pts := PackedVector2Array()
	if aegis_front_only:
		var x := facing * 16.0
		for i in 7:
			var t := float(i) / 6.0
			pts.append(Vector2(x + facing * sin(t * PI) * 6.0, -h * 0.95 + t * h * 0.9))
	else:
		for i in 7:
			var ang := TAU * float(i) / 6.0 + PI / 6.0
			pts.append(Vector2(cos(ang) * 26.0, -h * 0.5 + sin(ang) * h * 0.6))
		draw_colored_polygon(pts, fill)
	draw_polyline(pts, col, 1.0)
	# Hex cells along the field.
	for i in range(0, pts.size() - 1, 2):
		var c := pts[i].lerp(pts[i + 1], 0.5)
		draw_arc(c, 3.0, 0.0, TAU, 6, col, 1.0)


## Maybe leave a crafting material behind, a step away from any other drop.
func _drop_salvage() -> void:
	var id := salvage if salvage != &"" or aegis_max <= 0 else &"aegis_glass"
	if id == &"" or randf() >= salvage_chance:
		return
	var pickup := _make_pickup(id, position - Vector2(12.0 * facing, 0))
	_place_drop.call_deferred(pickup, get_parent())
