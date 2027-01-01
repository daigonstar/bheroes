class_name CustomBoss
extends BossBody
## Data-driven boss driven by a BossData resource. Applies stats, sprite sheet,
## moves, specials, phase transitions, habit counters, and the predictability
## multiplier without requiring a dedicated GDScript per boss.

@export var boss_data: BossData
@export var close_range := 64.0
@export var arena := Vector2.ZERO
@export_range(0.0, 3.0, 0.05) var predictability_multiplier := 1.0

var _rng := RandomNumberGenerator.new()
var _move_map: Dictionary = {}  # StringName -> BossMoveData
var _cycle_index := 0
var _last_pick: StringName = &""
var _dash_from_x := 0.0
var _dash_to_x := 0.0
var _spawned_helpers: Array[Node] = []


func _ready() -> void:
	_rng.randomize()
	if boss_data != null:
		apply_boss_data(boss_data)
	super()


func set_rng_seed(seed_value: int) -> void:
	_rng.seed = seed_value


## Copies every setting from `data` onto this BossBody and updates its shapes.
func apply_boss_data(data: BossData) -> void:
	boss_data = data
	if data == null:
		return

	display_name = data.display_name
	sprite_sheet = data.sprite_sheet
	tint = data.tint
	max_hp = maxi(data.max_hp, 1)
	hp = max_hp
	walk_speed = data.walk_speed
	sight_range = data.sight_range
	close_range = data.close_range
	xp_reward = data.xp_reward
	credit_reward = data.credit_reward
	drop_item = data.drop_item
	salvage = data.salvage
	salvage_chance = data.salvage_chance
	supply_drop_mult = data.supply_drop_mult

	power = data.power
	bite = data.bite
	poise_max = data.poise_max
	poise = poise_max
	poise_stagger = data.poise_stagger
	poise_wait = data.poise_wait
	poise_refill = data.poise_refill
	braced = data.braced
	opening = data.opening
	stagger_damage_scale = data.stagger_damage_scale
	parry_opening = data.parry_opening
	pace = data.pace
	late_swings = data.late_swings
	turns_at = data.turns_at
	last_stand_at = data.last_stand_at
	weak_bonus = data.weak_bonus
	weak_words = data.weak_words
	super_most = data.super_most
	finisher_most = data.finisher_most

	aegis_max = data.aegis_max
	aegis_hp = aegis_max
	aegis_front_only = data.aegis_front_only
	aegis_regen = data.aegis_regen
	aegis_breakers = data.aegis_breakers

	predictability_multiplier = maxf(data.predictability_multiplier, 0.0)
	patience = data.patience
	patience_late = data.patience_late
	counter_opening = data.counter_opening

	_move_map.clear()
	for m in data.moves:
		if m != null and m.id != &"":
			_move_map[m.id] = m

	_apply_collision_sizes(data.body_size, data.hurtbox_size)


func _apply_collision_sizes(b_size: Vector2, h_size: Vector2) -> void:
	var body_node := get_node_or_null(^"Body") as CollisionShape2D
	if body_node and body_node.shape is RectangleShape2D:
		var b_shape := (body_node.shape as RectangleShape2D).duplicate() as RectangleShape2D
		b_shape.size = Vector2(maxf(b_size.x, 8.0), maxf(b_size.y, 16.0))
		body_node.shape = b_shape
		body_node.position = Vector2(0.0, -b_shape.size.y * 0.5)
	var hurt_node := get_node_or_null(^"Hurtbox/Shape") as CollisionShape2D
	if hurt_node and hurt_node.shape is RectangleShape2D:
		var h_shape := (hurt_node.shape as RectangleShape2D).duplicate() as RectangleShape2D
		h_shape.size = Vector2(maxf(h_size.x, 8.0), maxf(h_size.y, 16.0))
		hurt_node.shape = h_shape
		hurt_node.position = Vector2(0.0, -h_shape.size.y * 0.5)


## Late-swing probability scaled by predictability_multiplier.
func effective_late_swings() -> float:
	return clampf(late_swings * maxf(predictability_multiplier, 0.0), 0.0, 0.85)


## Anti-mash patience scaled inversely by predictability_multiplier (0.0 = forgiving,
## higher values = boss adapts sooner).
func effective_patience() -> float:
	var base := patience_late if (turned or desperate) else patience
	if base <= 0.0:
		return 0.0
	var mult := maxf(predictability_multiplier, 0.0)
	if mult <= 0.01:
		return base * 1.5
	return clampf(base / lerpf(0.65, 1.0, minf(mult, 1.0)) if mult < 1.0 else base / sqrt(mult), BossRead.LEAST, 18.0)


func start_move(move: EnemyMove) -> void:
	# Temporarily apply scaled late_swings so BossBody.start_move uses it.
	var saved_late := late_swings
	late_swings = effective_late_swings()
	super(move)
	late_swings = saved_late


func _turns_aside(hit: HitInfo) -> bool:
	var saved_p := patience
	var saved_pl := patience_late
	var eff := effective_patience()
	patience = eff
	patience_late = eff
	var result := super(hit)
	patience = saved_p
	patience_late = saved_pl
	return result


func _current_phase_level() -> int:
	if desperate:
		return 3
	if turned:
		return 2
	return 1


## Chooses the next move for a given horizontal distance to the target.
func pick_move_for_distance(dx: float) -> BossMoveData:
	if boss_data == null or boss_data.moves.is_empty():
		return null

	var phase_lvl := _current_phase_level()
	var eligible: Array[BossMoveData] = []
	var fallback: Array[BossMoveData] = []
	for m in boss_data.moves:
		if m == null or m.weight <= 0.0 or m.phase_min > phase_lvl:
			continue
		fallback.append(m)
		if dx >= m.min_range and dx <= m.max_range:
			eligible.append(m)

	var pool := eligible if not eligible.is_empty() else fallback
	if pool.is_empty():
		return null

	# At predictability_multiplier == 0.0, rotate deterministically through eligible moves.
	if predictability_multiplier <= 0.01:
		var picked := pool[_cycle_index % pool.size()]
		_cycle_index += 1
		return picked

	# Higher predictability_multiplier flattens weights and avoids repeating the last move.
	var total := 0.0
	var weights: Array[float] = []
	var variance := clampf(predictability_multiplier, 0.0, 3.0)
	for m in pool:
		var w := maxf(m.weight, 0.05)
		if variance > 1.0:
			w = lerpf(w, 1.0, clampf((variance - 1.0) * 0.4, 0.0, 0.8))
		if m.id == _last_pick and pool.size() > 1:
			w *= clampf(0.55 / maxf(variance, 0.5), 0.1, 0.6)
		weights.append(w)
		total += w

	var roll := _rng.randf() * total
	var acc := 0.0
	for i in pool.size():
		acc += weights[i]
		if roll <= acc:
			return pool[i]
	return pool.back()


func _think(delta: float) -> void:
	if _carry_on():
		return
	var target := find_target()
	if target == null:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		return
	face(target)

	if turns_at > 0.0 and not turned and hp <= max_hp * turns_at:
		var p2 := _move_map.get(boss_data.phase_two_move) as BossMoveData if boss_data else null
		if p2 != null:
			_second_half(p2.to_enemy_move())
			return
		turned = true
		turning.emit(0.4)

	var dx := absf(target.global_position.x - global_position.x)
	if _cooldown > 0.0:
		state = State.CHASE
		var near := dx <= close_range * 0.85
		velocity.x = move_toward(velocity.x, 0.0 if near else walk_speed * facing, 600.0 * delta)
		_play(&"guard" if near else &"walk")
		return

	var chosen := pick_move_for_distance(dx)
	if chosen == null:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		return

	_last_pick = chosen.id
	_queue.clear()
	_enqueue_follow_ups(chosen)
	start_move(chosen.to_enemy_move())


func _enqueue_follow_ups(first: BossMoveData) -> void:
	var seen := {first.id: true}
	var cur := first
	while cur.follow_up_id != &"" and not seen.has(cur.follow_up_id):
		var next_move := _move_map.get(cur.follow_up_id) as BossMoveData
		if next_move == null:
			break
		seen[next_move.id] = true
		_queue.append(next_move.to_enemy_move())
		cur = next_move


func _answer_to(habit: StringName) -> EnemyMove:
	if boss_data == null:
		return null
	var ref_id: StringName = &""
	match habit:
		BossRead.MASHING:
			ref_id = boss_data.answer_mashing
		BossRead.GUARDING:
			ref_id = boss_data.answer_guarding
		BossRead.JUMPING:
			ref_id = boss_data.answer_jumping
	var data := _move_map.get(ref_id) as BossMoveData
	return data.to_enemy_move() if data else null


func _punish_heal() -> EnemyMove:
	if boss_data == null:
		return null
	var data := _move_map.get(boss_data.punish_heal_move) as BossMoveData
	return data.to_enemy_move() if data else null


func _windup_tick(move: EnemyMove, _delta: float) -> void:
	var data := _move_map.get(move.id) as BossMoveData
	if data and data.special_kind == BossMoveData.SpecialKind.PHASE_ROAR:
		_flash_color = data.special_color


func _move_started(move: EnemyMove) -> void:
	var data := _move_map.get(move.id) as BossMoveData
	if data == null or data.special_kind == BossMoveData.SpecialKind.NONE:
		return
	trigger_special(data)


func _active_tick(move: EnemyMove, _delta: float) -> void:
	var data := _move_map.get(move.id) as BossMoveData
	if data == null or data.special_kind != BossMoveData.SpecialKind.DASH_CROSS:
		return
	var t := clampf(_state_time / maxf(move.active, 0.05), 0.0, 1.0)
	global_position.x = lerpf(_dash_from_x, _dash_to_x, t)


## Executes the configured special behaviour for a BossMoveData.
func trigger_special(data: BossMoveData) -> void:
	if data == null or get_parent() == null:
		return
	match data.special_kind:
		BossMoveData.SpecialKind.PROJECTILE:
			_fire_projectiles(data)
		BossMoveData.SpecialKind.SHOCKWAVE:
			_fire_shockwaves(data)
		BossMoveData.SpecialKind.STRIKE_LINES:
			_fire_strike_lines(data)
		BossMoveData.SpecialKind.DASH_CROSS:
			_start_dash_cross(data)
		BossMoveData.SpecialKind.PHASE_ROAR:
			_fire_phase_roar(data)
		BossMoveData.SpecialKind.SUMMON:
			_fire_summon(data)


func _fire_projectiles(data: BossMoveData) -> void:
	var count := maxi(data.special_count, 1)
	var origin := global_position + Vector2(facing * 20.0, -34.0)
	var base_angle := 0.0 if facing >= 0 else PI
	var spread_rad := deg_to_rad(data.special_spread)
	for i in count:
		var offset := (float(i) - float(count - 1) * 0.5) * spread_rad
		var dir := Vector2.from_angle(base_angle + offset)
		Bolt.fire(get_parent(), origin, dir * data.special_speed, {
			"damage": maxi(data.damage + extra_damage, 1),
			"color": data.special_color,
			"source": self,
			"bite": bite,
			"launches": data.launches,
			"ember_drain": data.ember_drain,
		})


func _fire_shockwaves(data: BossMoveData) -> void:
	var count := maxi(data.special_count, 1)
	for i in count:
		var dir_x := float(facing) if count == 1 else (-1.0 if i % 2 == 0 else 1.0)
		var speed := data.special_speed * (1.0 + 0.15 * float(i / 2))
		Bolt.fire(get_parent(), global_position + Vector2(dir_x * 16.0, 0.0), Vector2(dir_x * speed, 0.0), {
			"damage": maxi(data.damage + extra_damage, 1),
			"color": data.special_color,
			"source": self,
			"bite": bite,
			"ground": true,
			"size": Vector2(22, 18),
			"sfx": &"shock_slam",
		})


func _fire_strike_lines(data: BossMoveData) -> void:
	var count := maxi(data.special_count, 1)
	var target := find_target()
	var centre_x := target.global_position.x if target else global_position.x + facing * 120.0
	var spacing := maxf(data.special_spread, 36.0)
	for i in count:
		var x := centre_x + (float(i) - float(count - 1) * 0.5) * spacing
		if arena != Vector2.ZERO:
			x = clampf(x, arena.x + 24.0, arena.y - 24.0)
		StrikeLine.warn(get_parent(), Vector2(x, global_position.y - 260.0), Vector2.DOWN, 280.0, {
			"wait": maxf(data.special_wait, 0.25),
			"damage": maxi(data.damage + extra_damage, 1),
			"bite": bite,
			"unblockable": data.unblockable,
			"color": data.special_color,
			"source": self,
		})


func _start_dash_cross(data: BossMoveData) -> void:
	_dash_from_x = global_position.x
	if arena != Vector2.ZERO:
		var left_dist := absf(global_position.x - arena.x)
		var right_dist := absf(arena.y - global_position.x)
		_dash_to_x = arena.y - 48.0 if left_dist < right_dist else arena.x + 48.0
		facing = 1 if _dash_to_x >= _dash_from_x else -1
	else:
		_dash_to_x = global_position.x + facing * maxf(data.special_speed, 200.0)


func _fire_phase_roar(data: BossMoveData) -> void:
	extra_damage += maxi(data.special_power_bonus, 0)
	GameFeel.shake(maxf(data.shake, 4.0), 0.35)
	AttackFx.impact(get_parent(), global_position + Vector2(0, -36), data.special_color, 64.0)


func _fire_summon(data: BossMoveData) -> void:
	if data.summon_scene.strip_edges() == "" or not ResourceLoader.exists(data.summon_scene):
		return
	var packed := load(data.summon_scene) as PackedScene
	if packed == null:
		return
	var count := clampi(data.special_count, 1, 4)
	for i in count:
		var helper := packed.instantiate() as Node2D
		if helper == null:
			continue
		var offset := (float(i) - float(count - 1) * 0.5) * maxf(data.special_spread, 70.0)
		var x := global_position.x + offset
		if arena != Vector2.ZERO:
			x = clampf(x, arena.x + 48.0, arena.y - 48.0)
		helper.position = Vector2(x, global_position.y - 120.0)
		if helper is Enemy:
			(helper as Enemy).sight_range = 900.0
			(helper as Enemy).supply_drop_mult = 2.5
		get_parent().add_child(helper)
		_spawned_helpers.append(helper)


func clear_helpers() -> void:
	for h in _spawned_helpers:
		if is_instance_valid(h):
			h.queue_free()
	_spawned_helpers.clear()
