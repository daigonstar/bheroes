class_name RailBeam
extends Node2D
## One rail-lance shot: a straight beam that lands the instant it is fired,
## stops at the first wall and fades. RailBeam.end_point() gives the same line
## for the aiming laser, so what you see is what gets hit. Guard blocks it; a
## dodge, ducking under it or stepping off the line avoids it.

const LAYER_WORLD := 1
const THICKNESS := 14.0
const FADE := 0.35

var to := Vector2.ZERO
var color := Color(1.0, 0.35, 0.3)
## See HitInfo.
var bite := 0.0
var unblockable := false
## How many times wider than usual to draw it.
var width := 1.0
var _age := 0.0


static func end_point(node: Node2D, from: Vector2, dir: Vector2, length: float) -> Vector2:
	var query := PhysicsRayQueryParameters2D.create(from, from + dir * length, LAYER_WORLD)
	var result := node.get_world_2d().direct_space_state.intersect_ray(query)
	return result["position"] if not result.is_empty() else from + dir * length


static func fire(parent: Node, from: Vector2, dir: Vector2, length: float, source: Node2D, damage := 14, tint := Color(1.0, 0.35, 0.3), p_bite := 0.0, p_unblockable := false) -> RailBeam:
	var beam := RailBeam.new()
	beam.color = tint
	beam.bite = p_bite
	beam.unblockable = p_unblockable
	beam.z_index = 16
	parent.add_child(beam)
	beam.global_position = from
	beam.to = end_point(beam, from, dir, length) - from
	Sfx.play_at(&"turret_fire", from)
	AttackFx.muzzle(parent, from, tint, dir)
	AttackFx.impact(parent, from + beam.to, tint, 16.0)
	GameFeel.shake(2.0, 0.15)
	if damage > 0:
		beam._hit(source, damage)
	return beam


func _hit(source: Node2D, damage: int) -> void:
	for hero: Node in get_tree().get_nodes_in_group(&"hero"):
		if not hero is HeroController:
			continue
		# From 2 px over the floor to 54, or only as high as the hero is ducking.
		var top := minf(54.0, (hero as HeroController).hero.crouch_height) if (hero as HeroController).is_crouching() else 54.0
		var chest: Vector2 = hero.global_position + Vector2(0, -(top + 2.0) / 2.0)
		var near := Geometry2D.get_closest_point_to_segment(chest, global_position, global_position + to)
		if absf(near.x - chest.x) > THICKNESS or absf(near.y - chest.y) > (top - 2.0) / 2.0 + THICKNESS / 2.0:
			continue
		var hit := HitInfo.new()
		hit.damage = damage
		hit.bite = bite
		hit.unblockable = unblockable
		hit.facing = 1 if to.x >= 0.0 else -1
		hit.knockback = Vector2(190 * hit.facing, -110)
		hit.hitstun = 0.35
		hit.hitstop = 0.08
		hit.shake = 3.0
		hit.source = source
		if (hero as HeroController).take_hit(hit):
			AttackFx.impact(get_parent(), chest, color, float(damage), hit.facing)


func _process(delta: float) -> void:
	_age += delta
	if _age >= FADE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var a := 1.0 - _age / FADE
	draw_line(Vector2.ZERO, to, Color(color, 0.3 * a), THICKNESS * width * (0.6 + a * 0.6))
	draw_line(Vector2.ZERO, to, Color(color, a), (5.0 * a + 1.0) * width)
	draw_line(Vector2.ZERO, to, Color(1, 0.96, 0.9, a), 2.0 * width)
