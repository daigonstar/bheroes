class_name AttackFx
extends RefCounted
## Light and particle effects for every attack, shared by heroes, enemies,
## projectiles and the boss. Everything here is fire-and-forget: each call
## adds short-lived nodes to `parent` (usually the level) that free themselves.
##
##   swing()        when an attack's hitbox goes live: a glow in the arc plus
##                  a fan of streaks and embers in the attack's colour.
##   impact()       when a hit connects: a bright flash of light, sparks,
##                  slow drifting embers and a shock ring. Bigger for heavy hits.
##   guard_impact() a blocked or parried hit, or a hit on an Aegis.
##   muzzle()       a gun or bolt firing: a quick flash and a few sparks.
##   flash_light()  just the light: a PointLight2D that fades out.
##
## Each light is three things: a PointLight2D that lights the sprites, an
## OmniLight3D that lights the 3D street behind them (only in levels whose 3D
## set is in the "set_3d" group, 40 px = 1 m), and a soft additive halo so
## the flash reads even against dark backgrounds. Particles use additive
## blending so they glow.
## Godot docs: https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html
## and https://docs.godotengine.org/en/stable/tutorials/2d/particle_systems_2d.html

## Set false (e.g. from a settings menu later) to turn every effect off.
static var enabled := true

static var _light_tex: Texture2D
static var _add_mat: CanvasItemMaterial

const PX_PER_M := 40.0
## How far in front of the gameplay plane the 3D light sits, in metres.
const LIGHT_3D_DEPTH := 1.2


static func _light_texture() -> Texture2D:
	if _light_tex == null:
		var grad := Gradient.new()
		grad.set_color(0, Color(1, 1, 1, 1))
		grad.set_color(1, Color(1, 1, 1, 0))
		grad.add_point(0.35, Color(1, 1, 1, 0.55))
		var tex := GradientTexture2D.new()
		tex.gradient = grad
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = 64
		tex.height = 64
		_light_tex = tex
	return _light_tex


static func _additive() -> CanvasItemMaterial:
	if _add_mat == null:
		_add_mat = CanvasItemMaterial.new()
		_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _add_mat


## A light that flares up and fades out. radius is in pixels.
static func flash_light(parent: Node, at: Vector2, color: Color, energy := 1.6, radius := 64.0, duration := 0.18) -> PointLight2D:
	if not enabled or parent == null or not parent.is_inside_tree():
		return null
	var light := PointLight2D.new()
	light.name = "AttackLight"
	light.texture = _light_texture()
	light.texture_scale = radius / 32.0
	light.color = color
	light.energy = energy
	light.position = at
	light.add_to_group(&"attack_light")
	parent.add_child(light)
	var tw := light.create_tween()
	tw.set_ignore_time_scale(true)  # fades on the wall clock, so hit-stop doesn't hold it
	tw.tween_property(light, "energy", 0.0, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	# Soft halo on top of everything (a child, so it follows a moving light).
	var halo := Sprite2D.new()
	halo.texture = _light_texture()
	halo.scale = Vector2.ONE * radius / 32.0 * 0.6
	halo.modulate = Color(color, clampf(energy * 0.22, 0.0, 0.6))
	halo.material = _additive()
	halo.z_as_relative = false
	halo.z_index = 19
	light.add_child(halo)
	# The same light in the 3D set, so walls, shutters and the wet street catch it.
	var set_3d := parent.get_tree().get_first_node_in_group(&"set_3d") as Node3D
	if set_3d:
		var omni := OmniLight3D.new()
		omni.light_color = color
		omni.light_energy = energy * 1.5
		omni.omni_range = radius / PX_PER_M * 1.6
		omni.omni_attenuation = 1.5
		set_3d.add_child(omni)
		omni.global_position = Vector3(light.global_position.x / PX_PER_M, -light.global_position.y / PX_PER_M, LIGHT_3D_DEPTH)
		var follow := _Follow3D.new()
		follow.target = omni
		follow.depth = LIGHT_3D_DEPTH
		light.add_child(follow)
		tw.parallel().tween_property(omni, "light_energy", 0.0, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(halo, "modulate:a", 0.0, duration)
	tw.tween_callback(light.queue_free)
	return light


static func _particles(parent: Node, at: Vector2, amount: int, lifetime: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = maxi(amount, 1)
	p.lifetime = lifetime
	p.explosiveness = 1.0
	p.position = at
	p.z_index = 20
	p.material = _additive()
	p.add_to_group(&"attack_particles")
	parent.add_child(p)
	p.finished.connect(p.queue_free)
	return p


static func _fade(color: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(color.lightened(0.5), 1.0))
	g.set_color(1, Color(color, 0.0))
	return g


## The hitbox going live: a glow in the swing and streaks fanning forward.
## rect is the attack's hitbox in global coordinates; heavy makes it bigger.
static func swing(parent: Node, rect: Rect2, facing: int, color: Color, heavy := false) -> void:
	if not enabled or parent == null or not parent.is_inside_tree():
		return
	var centre := rect.get_center()
	var size := maxf(rect.size.x, rect.size.y)
	flash_light(parent, centre, color, 1.4 if heavy else 0.9, size * (1.3 if heavy else 1.0), 0.22 if heavy else 0.14)
	# Streaks: fast, stretched along the swing direction.
	var streaks := _particles(parent, centre, 14 if heavy else 8, 0.18)
	streaks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	streaks.emission_rect_extents = rect.size * 0.45
	streaks.direction = Vector2(facing, -0.25)
	streaks.spread = 25.0
	streaks.gravity = Vector2.ZERO
	streaks.initial_velocity_min = 140.0
	streaks.initial_velocity_max = 260.0
	streaks.damping_min = 400.0
	streaks.damping_max = 600.0
	streaks.particle_flag_align_y = true
	streaks.scale_amount_min = 2.0
	streaks.scale_amount_max = 3.0
	streaks.color_ramp = _fade(color)
	streaks.emitting = true
	# A few embers that float up from the arc.
	var embers := _particles(parent, centre, 6 if heavy else 3, 0.5)
	embers.explosiveness = 0.6
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = rect.size * 0.4
	embers.direction = Vector2(facing * 0.4, -1)
	embers.spread = 40.0
	embers.gravity = Vector2(0, -20)
	embers.initial_velocity_min = 15.0
	embers.initial_velocity_max = 45.0
	embers.color_ramp = _fade(color)
	embers.emitting = true


## A hit connecting. strength ~ damage: it scales the flash and the spray.
static func impact(parent: Node, at: Vector2, color: Color, strength := 10.0, facing := 0) -> void:
	if not enabled or parent == null or not parent.is_inside_tree():
		return
	var big := clampf(strength / 30.0, 0.0, 1.0)
	flash_light(parent, at, color.lightened(0.2), 1.8 + big * 1.4, 56.0 + big * 56.0, 0.22 + big * 0.14)
	# Sparks: fast, short, heavy, thrown away from the attacker.
	var sparks := _particles(parent, at, 10 + int(strength * 0.6), 0.28)
	sparks.direction = Vector2(facing, -0.4) if facing != 0 else Vector2.UP
	sparks.spread = 70.0 if facing != 0 else 180.0
	sparks.gravity = Vector2(0, 420)
	sparks.initial_velocity_min = 90.0
	sparks.initial_velocity_max = 200.0 + big * 120.0
	sparks.particle_flag_align_y = true
	sparks.scale_amount_min = 2.0
	sparks.scale_amount_max = 3.0
	sparks.color_ramp = _fade(color)
	sparks.emitting = true
	# Embers that hang in the air and drift up.
	var embers := _particles(parent, at, 4 + int(big * 8.0), 0.7)
	embers.spread = 180.0
	embers.gravity = Vector2(0, -30)
	embers.initial_velocity_min = 10.0
	embers.initial_velocity_max = 50.0
	embers.damping_min = 20.0
	embers.damping_max = 40.0
	embers.scale_amount_min = 1.5
	embers.scale_amount_max = 2.5
	embers.color_ramp = _fade(color)
	embers.emitting = true
	_ring(parent, at, color, 10.0 + big * 14.0, 0.16 + big * 0.08)
	_burst(parent, at, color, 15.0 + big * 25.0, facing)


## A blocked or parried hit, or a hit glancing off an Aegis: cooler, sharper.
static func guard_impact(parent: Node, at: Vector2, color: Color, strength := 10.0) -> void:
	if not enabled or parent == null or not parent.is_inside_tree():
		return
	flash_light(parent, at, color, 1.2 + clampf(strength / 30.0, 0.0, 1.0), 48.0, 0.12)
	var sparks := _particles(parent, at, 8 + int(strength * 0.3), 0.2)
	sparks.spread = 180.0
	sparks.gravity = Vector2(0, 300)
	sparks.initial_velocity_min = 80.0
	sparks.initial_velocity_max = 180.0
	sparks.particle_flag_align_y = true
	sparks.color_ramp = _fade(color)
	sparks.emitting = true
	_ring(parent, at, color, 8.0, 0.12)


## A gun or bolt firing.
static func muzzle(parent: Node, at: Vector2, color: Color, direction := Vector2.RIGHT) -> void:
	if not enabled or parent == null or not parent.is_inside_tree():
		return
	flash_light(parent, at, color.lightened(0.3), 1.3, 40.0, 0.08)
	var p := _particles(parent, at, 5, 0.14)
	p.direction = direction
	p.spread = 30.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 140.0
	p.color_ramp = _fade(color)
	p.emitting = true


## Dark smoke that hangs for a moment and drifts up (Kuro's Smoke Vanish).
static func smoke(parent: Node, at: Vector2, amount := 12) -> void:
	if not enabled or parent == null or not parent.is_inside_tree():
		return
	var p := _particles(parent, at, amount, 0.45)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(8, 22)
	p.direction = Vector2(0, -1)
	p.spread = 60.0
	p.gravity = Vector2(0, -40)
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 26.0
	p.scale_amount_min = 3.0
	p.scale_amount_max = 7.0
	var ramp := Gradient.new()  # _fade() starts bright, for sparks
	ramp.set_color(0, Color(0.2, 0.17, 0.26, 0.85))
	ramp.set_color(1, Color(0.2, 0.17, 0.26, 0.0))
	p.color_ramp = ramp
	p.material = null  # additive light would make smoke glow
	p.emitting = true


## A wide ring of light around somebody (Volt's EMP Pulse).
static func pulse(parent: Node, at: Vector2, color: Color, radius: float) -> void:
	if not enabled or parent == null or not parent.is_inside_tree():
		return
	flash_light(parent, at, color, 2.2, radius * 1.4, 0.3)
	for i in 3:
		_ring(parent, at, color, radius * (0.55 + 0.22 * i), 0.28 + 0.06 * i)


## A tinted silhouette ghost trailing behind a fast lunge or combo finisher.
static func afterimage(parent: Node, source: AnimatedSprite2D, tint: Color, duration := 0.22) -> void:
	if not enabled or parent == null or source == null or not parent.is_inside_tree() or source.sprite_frames == null:
		return
	var tex := source.sprite_frames.get_frame_texture(source.animation, source.frame)
	if tex == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = tex
	ghost.centered = source.centered
	ghost.offset = source.offset
	ghost.flip_h = source.flip_h
	ghost.flip_v = source.flip_v
	ghost.modulate = Color(tint.lightened(0.2), 0.6)
	ghost.material = _additive()
	ghost.z_index = 18
	ghost.add_to_group(&"afterimage")
	parent.add_child(ghost)
	ghost.global_transform = source.global_transform
	var tw := ghost.create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(ghost, "modulate:a", 0.0, duration).set_ease(Tween.EASE_OUT)
	tw.tween_callback(ghost.queue_free)


## Signature visual effect for character-specific combo branches and finishers.
static func combo_finisher(parent: Node, style: StringName, rect: Rect2, origin: Vector2, facing: int, color: Color) -> void:
	if not enabled or parent == null or not parent.is_inside_tree():
		return
	var centre := rect.get_center()
	match style:
		&"flame_vortex":
			flash_light(parent, centre, color.lightened(0.15), 2.4, 96.0, 0.3)
			_slash_arc(parent, centre, color, maxf(rect.size.x, rect.size.y) * 0.62, facing, -0.85, 0.22)
			_ring(parent, origin + Vector2(0, -10), color, 34.0, 0.22)
			var pillar := _particles(parent, origin + Vector2(facing * 12, -12), 20, 0.38)
			pillar.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			pillar.emission_rect_extents = Vector2(18, 12)
			pillar.direction = Vector2(facing * 0.2, -1)
			pillar.spread = 28.0
			pillar.gravity = Vector2(0, -120)
			pillar.initial_velocity_min = 120.0
			pillar.initial_velocity_max = 260.0
			pillar.scale_amount_min = 2.5
			pillar.scale_amount_max = 4.5
			pillar.color_ramp = _fade(color)
			pillar.emitting = true
		&"forge_slam":
			flash_light(parent, centre, color.lightened(0.25), 2.8, 112.0, 0.32)
			_slash_arc(parent, centre, color, rect.size.x * 0.7, facing, 0.35, 0.24)
			_ring(parent, origin + Vector2(facing * 26, -8), color, 44.0, 0.24)
			_ring(parent, origin + Vector2(facing * 26, -8), color.lightened(0.4), 26.0, 0.16)
			var embers := _particles(parent, origin + Vector2(facing * 24, -8), 22, 0.45)
			embers.direction = Vector2(facing * 0.5, -1)
			embers.spread = 65.0
			embers.gravity = Vector2(0, 380)
			embers.initial_velocity_min = 120.0
			embers.initial_velocity_max = 280.0
			embers.scale_amount_min = 2.0
			embers.scale_amount_max = 4.0
			embers.color_ramp = _fade(color)
			embers.emitting = true
		&"petal_cyclone":
			flash_light(parent, centre, color.lightened(0.3), 2.1, 92.0, 0.26)
			_slash_arc(parent, centre, color, maxf(rect.size.x, rect.size.y) * 0.65, facing, -0.35, 0.2)
			_slash_arc(parent, centre + Vector2(facing * 6, -6), color.lightened(0.4), maxf(rect.size.x, rect.size.y) * 0.5, facing, 0.45, 0.18)
			var petals := _particles(parent, centre, 18, 0.55)
			petals.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			petals.emission_rect_extents = rect.size * 0.45
			petals.direction = Vector2(facing, -0.5)
			petals.spread = 80.0
			petals.gravity = Vector2(0, 60)
			petals.initial_velocity_min = 60.0
			petals.initial_velocity_max = 180.0
			petals.angular_velocity_min = -180.0
			petals.angular_velocity_max = 180.0
			petals.scale_amount_min = 2.0
			petals.scale_amount_max = 3.5
			petals.color_ramp = _fade(color.lightened(0.2))
			petals.emitting = true
		&"shadow_echo":
			flash_light(parent, centre, color, 2.2, 88.0, 0.24)
			smoke(parent, origin + Vector2(-facing * 8, -28), 10)
			_slash_arc(parent, centre, color, maxf(rect.size.x, rect.size.y) * 0.68, facing, -0.65, 0.2)
			_slash_arc(parent, centre, color.lightened(0.35), maxf(rect.size.x, rect.size.y) * 0.62, facing, 0.65, 0.22)
		&"arc_discharge":
			flash_light(parent, centre, color.lightened(0.3), 2.5, 108.0, 0.28)
			_lightning_arc(parent, origin + Vector2(0, -34), centre + Vector2(facing * rect.size.x * 0.45, -rect.size.y * 0.25), color, 0.22)
			_lightning_arc(parent, origin + Vector2(0, -34), centre + Vector2(facing * rect.size.x * 0.35, rect.size.y * 0.25), color.lightened(0.35), 0.18)
			_ring(parent, centre, color, maxf(rect.size.x, rect.size.y) * 0.48, 0.22)


static func _slash_arc(parent: Node, at: Vector2, color: Color, radius: float, facing: int, tilt: float, duration: float) -> void:
	var arc := _SlashArc.new()
	arc.position = at
	arc.color = color
	arc.radius = maxf(radius, 22.0)
	arc.facing = facing
	arc.tilt = tilt
	arc.duration = duration
	arc.z_index = 22
	arc.material = _additive()
	arc.add_to_group(&"combo_fx")
	parent.add_child(arc)


static func _lightning_arc(parent: Node, from_pt: Vector2, to_pt: Vector2, color: Color, duration: float) -> void:
	var bolt := _LightningArc.new()
	bolt.from_pt = from_pt
	bolt.to_pt = to_pt
	bolt.color = color
	bolt.duration = duration
	bolt.z_index = 22
	bolt.material = _additive()
	bolt.add_to_group(&"combo_fx")
	parent.add_child(bolt)


## The white-hot star where a blow lands. It stands still through the hit-stop, so
## it's what the eye catches while everything is frozen.
static func _burst(parent: Node, at: Vector2, color: Color, size: float, facing: int) -> void:
	var burst := _Burst.new()
	burst.position = at.round()
	burst.color = color.lightened(0.25)
	burst.size = size
	burst.lean = float(facing)
	burst.z_index = 22
	burst.material = _additive()
	parent.add_child(burst)


## An expanding ring of light at the point of impact.
static func _ring(parent: Node, at: Vector2, color: Color, radius: float, duration: float) -> void:
	var ring := _Ring.new()
	ring.position = at
	ring.color = color.lightened(0.4)
	ring.radius = radius
	ring.duration = duration
	ring.z_index = 21
	ring.material = _additive()
	parent.add_child(ring)


## Keeps a 3D light over its 2D light and frees it with it.
class _Follow3D extends Node2D:
	var target: OmniLight3D
	var depth := 1.2

	func _process(_delta: float) -> void:
		if is_instance_valid(target):
			var p := global_position
			target.global_position = Vector3(p.x / 40.0, -p.y / 40.0, depth)

	func _exit_tree() -> void:
		if is_instance_valid(target):
			target.queue_free()


class _Burst extends Node2D:
	const DURATION := 0.07
	const SPIKES := 6
	var color := Color.WHITE
	var size := 14.0
	## 1 or -1: the spikes on that side are longer, the way the blow went.
	var lean := 0.0
	var _t := 0.0
	var _turn := randf_range(-0.35, 0.35)

	func _process(delta: float) -> void:
		_t += delta
		if _t >= DURATION:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := 1.0 - _t / DURATION
		_star(size, 3.5 * k, Color(color, 0.9 * k))
		_star(size * 0.6, 2.2 * k, Color(1, 1, 1, k))

	func _star(length: float, width: float, col: Color) -> void:
		if width < 0.2:
			return
		for i in SPIKES:
			var dir := Vector2.from_angle(_turn + TAU * i / SPIKES)
			var reach := length * (0.75 + (0.5 * dir.x * lean)) * (1.0 if i % 2 == 0 else 0.7)
			var side := dir.orthogonal() * width
			draw_colored_polygon(PackedVector2Array([side, dir * maxf(reach, 3.0), -side, -dir * width]), col)


class _Ring extends Node2D:
	var color := Color.WHITE
	var radius := 12.0
	var duration := 0.15
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if _t >= duration:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := _t / duration
		draw_arc(Vector2.ZERO, radius * (0.3 + k), 0.0, TAU, 16, Color(color, 1.0 - k), 2.0 * (1.0 - k) + 0.5)


## Sweeping glowing blade crescent drawn across a finisher's hitbox.
class _SlashArc extends Node2D:
	var color := Color.WHITE
	var radius := 36.0
	var facing := 1
	var tilt := 0.0
	var duration := 0.2
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if _t >= duration:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := _t / duration
		var fade := 1.0 - k
		var r := radius * (0.75 + 0.35 * k)
		var base := (0.0 if facing > 0 else PI) + tilt * facing
		var span := 1.15
		draw_arc(Vector2.ZERO, r, base - span, base + span, 14, Color(color, 0.85 * fade), 5.5 * fade + 1.0)
		draw_arc(Vector2.ZERO, r * 0.92, base - span * 0.85, base + span * 0.85, 12, Color(1, 1, 1, 0.9 * fade), 2.2 * fade + 0.5)


## Jagged procedural lightning bolt crackling between two points (Volt).
class _LightningArc extends Node2D:
	var from_pt := Vector2.ZERO
	var to_pt := Vector2.RIGHT * 40.0
	var color := Color.CYAN
	var duration := 0.2
	var _t := 0.0
	var _pts: PackedVector2Array = PackedVector2Array()

	func _ready() -> void:
		_rebuild()

	func _rebuild() -> void:
		_pts.clear()
		var steps := 6
		var dir := to_pt - from_pt
		var perp := dir.normalized().orthogonal()
		_pts.append(from_pt)
		for i in range(1, steps):
			var frac := float(i) / float(steps)
			_pts.append(from_pt.lerp(to_pt, frac) + perp * randf_range(-10.0, 10.0))
		_pts.append(to_pt)

	func _process(delta: float) -> void:
		_t += delta
		if _t >= duration:
			queue_free()
			return
		if int(_t * 60.0) % 3 == 0:
			_rebuild()
		queue_redraw()

	func _draw() -> void:
		if _pts.size() < 2:
			return
		var fade := 1.0 - _t / duration
		draw_polyline(_pts, Color(color, 0.85 * fade), 3.2 * fade + 0.8)
		draw_polyline(_pts, Color(1, 1, 1, 0.95 * fade), 1.4 * fade + 0.4)
