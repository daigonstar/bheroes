class_name Bolt
extends Node2D
## An enemy projectile: a pulse bolt, or (with ground on) a shockwave that
## runs along the floor. Hits the hero's hurtbox once and is gone; walls stop
## it. Guard blocks it, and a parry staggers whoever fired it.

const LAYER_WORLD := 1
## Every bolt in the air.
const GROUP := &"bolt"

var velocity := Vector2.ZERO
var damage := 8
var knockback := Vector2(120, -60)
var hitstun := 0.3
var launches := false
## Super meter this takes with it (see HitInfo).
var ember_drain := 0.0
## See HitInfo. A boss's own shots get it from the boss.
var bite := 0.0
var life := 3.0
var size := Vector2(10, 4)
var color := Color(0.4, 0.95, 1.0)
var source: Node2D
## Shockwave: grows a little and stays on the floor.
var ground := false
## Sound when fired (an event in scripts/core/sfx.gd); &"" for none.
var sfx := &"enemy_shot"

var _age := 0.0
## The light the bolt carries (it lights the walls and sprites it passes).
var _glow: PointLight2D


static func fire(parent: Node, from: Vector2, vel: Vector2, props: Dictionary = {}) -> Bolt:
	var b := Bolt.new()
	b.velocity = vel
	for key: String in props:
		b.set(key, props[key])
	b.z_index = 15
	b.add_to_group(GROUP)
	parent.add_child(b)
	b.global_position = from
	if b.sfx != &"":
		Sfx.play_at(b.sfx, from)
	if not b.ground:
		AttackFx.muzzle(parent, from, b.color, vel.normalized())
	b._glow = AttackFx.flash_light(b, Vector2.ZERO, b.color, 0.8, 28.0 if not b.ground else 44.0, 999.0)
	return b


func _physics_process(delta: float) -> void:
	_age += delta
	position += velocity * delta
	var rect := Rect2(global_position - Vector2(size.x / 2.0, size.y if ground else size.y / 2.0), size)
	for box in Combat.query(get_world_2d(), rect, Combat.LAYER_HERO_HURTBOX):
		var hit := HitInfo.new()
		hit.damage = damage
		var dir := 1 if velocity.x >= 0.0 else -1
		hit.knockback = Vector2(knockback.x * dir, knockback.y)
		hit.hitstun = hitstun
		hit.launches = launches
		hit.ember_drain = ember_drain
		hit.bite = bite
		if is_instance_valid(source) and source is BossBody:
			hit.bite = maxf(bite, (source as BossBody).bite)
			hit.damage = roundi(damage * (source as BossBody).power)
		hit.hitstop = 0.05
		hit.shake = 1.5
		hit.facing = dir
		hit.source = source if is_instance_valid(source) else null
		if box.receive(hit):
			AttackFx.impact(get_parent(), rect.get_center(), color, float(damage), dir)
			queue_free()
			return
	if _hits_wall():
		AttackFx.guard_impact(get_parent(), global_position, color, 4.0)
		queue_free()
		return
	if _age >= life:
		queue_free()
	queue_redraw()


func _hits_wall() -> bool:
	var params := PhysicsPointQueryParameters2D.new()
	params.position = global_position + (Vector2(0, -size.y / 2.0) if ground else Vector2.ZERO)
	params.collision_mask = LAYER_WORLD
	return not get_world_2d().direct_space_state.intersect_point(params, 1).is_empty()


func _draw() -> void:
	var fade := clampf((life - _age) * 4.0, 0.0, 1.0)
	if ground:
		var h := size.y * (0.7 + 0.3 * sin(_age * 30.0))
		var w := size.x
		var pts := PackedVector2Array([Vector2(-w / 2, 0), Vector2(-w / 4, -h * 0.6), Vector2(0, -h),
			Vector2(w / 4, -h * 0.5), Vector2(w / 2, 0)])
		draw_colored_polygon(pts, Color(color, 0.55 * fade))
		draw_polyline(pts, Color(1, 0.95, 0.8, fade), 1.0)
	else:
		var dir := velocity.normalized() if velocity.length() > 0.1 else Vector2.RIGHT
		draw_line(-dir * size.x, Vector2.ZERO, Color(color, 0.35 * fade), size.y + 2.0)
		draw_line(-dir * size.x * 0.5, Vector2.ZERO, Color(color, fade), size.y)
		draw_circle(Vector2.ZERO, size.y * 0.6, Color(1, 1, 1, fade))
