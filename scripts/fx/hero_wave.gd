class_name HeroWave
extends Node2D
## A hero's travelling wave special (Sakura Wave): a crescent of compressed
## air and petals that flies straight ahead, hits each enemy it passes once
## through the hero's own hit code, and breaks on walls or at the end of its
## range. Built from particles so it reads at any weapon tint. With the "stars"
## look it's Kuro's three throwing stars, fanning out as they go.

const LAYER_WORLD := 1

var source: HeroController
var move: AttackData
var direction := 1
var color := Color(1, 0.2, 0.8)

var _travelled := 0.0
var _hit: Array = []
var _done := false
var _crescent: CPUParticles2D
var _petals: CPUParticles2D


func _ready() -> void:
	add_to_group(&"hero_projectile")
	z_index = 20
	scale.x = direction
	if move.projectile_look == "wave":
		_crescent = _make_crescent()
		_petals = _make_petals()
	var flight := move.projectile_range / maxf(move.projectile_speed, 1.0)
	AttackFx.flash_light(self, Vector2.ZERO, color, 1.4, 72.0, flight + 0.15)


func _physics_process(delta: float) -> void:
	if _done:
		return
	var step := move.projectile_speed * delta
	var from := global_position
	var lead := move.projectile_size.x * 0.5
	var to := from + Vector2((step + lead) * direction, 0.0)
	var ray := PhysicsRayQueryParameters2D.create(from, to, LAYER_WORLD)
	var wall := get_world_2d().direct_space_state.intersect_ray(ray)
	if not wall.is_empty():
		global_position = wall["position"] - Vector2(lead * direction, 0.0)
		_hit_enemies()
		_break(wall["position"])
		return
	global_position.x += step * direction
	_travelled += step
	_hit_enemies()
	if _travelled >= move.projectile_range:
		_break(global_position)
	queue_redraw()


func _hit_enemies() -> void:
	if is_instance_valid(source):
		var rect := Rect2(global_position - move.projectile_size * 0.5, move.projectile_size)
		source.projectile_hits(move, rect, _hit, direction)


## Bursts into petals and goes. Leaves the group at once, so nothing counts
## a wave that has already broken.
func _break(at: Vector2) -> void:
	_done = true
	remove_from_group(&"hero_projectile")
	AttackFx.impact(get_parent(), at, color, 12.0, direction)
	queue_free()


func _draw() -> void:
	# The blade of air itself, under the particles (facing right; scale.x flips it).
	if move.projectile_look == "stars":
		_draw_stars()
		return
	var fade := 1.0 - clampf(_travelled / maxf(move.projectile_range, 1.0), 0.0, 1.0) * 0.5
	draw_arc(Vector2(-6, 0), 20.0, -1.25, 1.25, 14, Color(color, 0.85 * fade), 5.0)
	draw_arc(Vector2(-9, 0), 17.0, -1.05, 1.05, 12, Color(1, 0.95, 1.0, 0.9 * fade), 1.5)


func _draw_stars() -> void:
	var out := clampf(_travelled / maxf(move.projectile_range, 1.0), 0.0, 1.0)
	for i: int in [-1, 0, 1]:
		var at := Vector2(-absf(i) * 7.0, i * lerpf(3.0, move.projectile_size.y * 0.42, out))
		var spin: float = _travelled * 0.09 + i
		draw_line(at - Vector2(20, i * 1.5), at, Color(color, 0.45), 1.5)
		var pts := PackedVector2Array()
		for k in 8:
			pts.append(at + Vector2.from_angle(spin + k * PI / 4.0) * (6.5 if k % 2 == 0 else 2.2))
		draw_colored_polygon(pts, Color(0.16, 0.15, 0.2))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.75, 0.76, 0.86), 1.0)


func _make_crescent() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = "Crescent"
	p.amount = 36
	p.lifetime = 0.16
	p.local_coords = true
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_POINTS
	var points := PackedVector2Array()
	for i in 13:
		var a := lerpf(-1.25, 1.25, i / 12.0)
		points.append(Vector2(-6, 0) + Vector2(cos(a), sin(a)) * 20.0)
	p.emission_points = points
	p.direction = Vector2(-1, 0)
	p.spread = 25.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 40.0
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.0
	p.color_ramp = _fade(color)
	p.material = AttackFx._additive()
	add_child(p)
	p.emitting = true
	return p


func _make_petals() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = "Petals"
	p.amount = 18
	p.lifetime = 0.45
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(6, 18)
	p.direction = Vector2(-1, -0.2)
	p.spread = 40.0
	p.gravity = Vector2(0, 90)
	p.initial_velocity_min = 20.0
	p.initial_velocity_max = 70.0
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.scale_amount_min = 1.5
	p.scale_amount_max = 2.5
	p.color_ramp = _fade(Color(1, 0.72, 0.86))
	add_child(p)
	p.emitting = true
	return p


static func _fade(c: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(c.lightened(0.5), 1.0))
	g.set_color(1, Color(c, 0.0))
	return g
