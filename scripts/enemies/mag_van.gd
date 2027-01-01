class_name MagVan
extends Node2D
## Phase 1 of the Archon Escort: the armoured grav truck (the "mag-van"), a
## real-time 3D model (the Blender kit's mag_van.glb) driven along the rail
## tunnel by this node. It floats on four grav pods: the body bobs, the pods
## throw cyan light and a shimmering lift field onto the floor, and the field
## flares when it revs and rams.
##
## Its weak point is the Aegis projector on the roof. A Phase-Weave dome
## covers it, and the dome's hurtbox is the dome you see (a half-disc sitting
## on the roof, see dome_polygon()); with the dome down only the projector
## itself can be hit. The dome: Flame Dash (or any hit that breaks Aegis) knocks the dome down
## for a few seconds, and so does ramming the tunnel's end. While it's down,
## hit the projector, from the roof (it's a one-way platform) or with a
## launcher from the ground.
##
## Moveset
##   arrive        grinds in from the dark, headlights first, drops 2 troopers
##   cruise        rolls along the rail while the roof turret fires bursts
##   rev + ram     headlights flare and the horn blares, then it charges the
##                 length of the arena; contact launches. Get on a ledge, on
##                 the roof, or Flame Dash through it
##   stunned       after a ram it sits against the buffer: the dome is down
##   deploy        rear door drops a trooper (up to 2 at a time)
##   grav slam     once the turret is gone: it lifts off its pods and drops, and a
##                 shockwave runs each way. Jump it (or be on the roof)
##   double ram    from then on it turns round and rams again, every other time
##   turret cut    at half health Sakura's Wave cuts the turret's rifle (story)
##   crash         projector gone: it slides back off the track against the far
##                 wall and stays there, out of the way (wreck_depth)

signal projector_destroyed
signal turret_cut
signal deploy_trooper(at: Vector2)
signal hp_changed(value: int, max_value: int)

enum Mode { OFF, ARRIVE, CRUISE, REV, RAM, STUNNED, CRASH, WRECK, SLAM }

const VAN_SCENE := preload("res://assets/3d/cinder_ward/kit/mag_van.glb")
## The same truck with its grav pods dead and grounded, for the wreck.
const WRECK_SCENE := preload("res://assets/3d/cinder_ward/kit/mag_van_wreck.glb")
const TURRET_SCENE := preload("res://assets/3d/cinder_ward/kit/mag_van_turret.glb")
const BARREL_SCENE := preload("res://assets/3d/cinder_ward/kit/mag_van_barrel.glb")
## Where the turret sits on the kit van (metres, model space), and where the
## barrel mounts on the turret. The barrel points along -x.
const TURRET_MOUNT := Vector3(2.925, 1.75, -0.55)
const BARREL_MOUNT := Vector3(-0.45, 0.25, 0.0)
const BARREL_TIP := Vector3(-1.08, 0.0, 0.0)
const LAYER_PLATFORM := 1 << 5
const PX_PER_M := 40.0
const LENGTH := 180.0
const HEIGHT := 70.0
## The Aegis dome: a half-disc on the roof around the projector (px).
const DOME_RADIUS := 44.0
const DOME_SEGMENTS := 12
## The bare projector (pylon + gem) once the dome is down (px).
const PROJECTOR_SIZE := Vector2(26, 42)
## Grav pods under the body: distance from the nose (px), as in the kit model.
const POD_X := [30.0, 150.0]
## Height of the pods' emitters above the floor (px).
const POD_BOTTOM := 13.0
## How far the hover bob moves the 3D body (m) and how fast.
const BOB_HEIGHT := 0.05
const BOB_SPEED := 3.2

@export var projector_max := 180
@export var cruise_speed := 70.0
@export var ram_speed := 400.0
@export var field_down_time := 3.4
## Metres the wreck slides back from the track, so nothing stands in the way.
@export var wreck_depth := 2.6
## Share of the van's hits that armour can't take away (see HitInfo).
@export_range(0.0, 1.0, 0.05) var bite := 0.45

## Where the van may go (its centre), set by the arena.
var min_x := 3900.0
var max_x := 4900.0
var mode := Mode.OFF
## Front faces this way (-1: left, like the wreck in the layout).
var dir := -1
var projector_hp := 180
var field_up := true:
	set(value):
		field_up = value
		_update_hurt_shape()
var turret_alive := true
var model: Node3D
## The truck body inside model (swapped for the wreck body when it crashes).
var body_model: Node3D
var set_root: Node3D

## Nothing moves or shoots while a scene plays.
var held := false

var _depth := 0.0
var _floor := 0.0
var _slammed := false
var _t := 0.0
var _field_timer := 0.0
var _rams := 0
var _shot_timer := 1.5
var _cruise_target := 0.0
var _arrive_x := 0.0
var _crash_from := Vector2.ZERO
var _crash_to := Vector2.ZERO
var _hit_this_ram: Array = []
var _flash := 0.0
var _headlight: OmniLight3D
var _turret: Node3D
var _barrel: Node3D
var _muzzle_light: OmniLight3D
var _muzzle_flash: MeshInstance3D
var _muzzle_time := 0.0
var _dressed: Ps1Set
var _light_2d: PointLight2D
var _grav_light: PointLight2D
var _hurt_shape: CollisionShape2D
var _shape_dome := false
var _roof: AnimatableBody2D
var _hurtbox: Hurtbox


func _ready() -> void:
	projector_hp = projector_max
	add_to_group(&"boss_part")
	_build_roof()
	_build_hurtbox()
	_build_light_2d()
	_build_grav_light()
	if set_root:
		var dressed := Ps1Set.new()
		dressed.name = "BossVan"
		set_root.add_child(dressed)
		body_model = VAN_SCENE.instantiate()
		dressed.add_child(body_model)
		dressed._dress(body_model)
		model = dressed
		_headlight = OmniLight3D.new()
		_headlight.light_color = Color(0.9, 0.95, 1.0)
		_headlight.omni_range = 7.0
		_headlight.light_energy = 1.5
		model.add_child(_headlight)
		_dressed = dressed
		_build_turret()
	_sync_model()


## The roof turret is its own 3D piece: the housing turns to track the hero,
## the barrel pitches, flashes on each shot and snaps off when it's cut.
func _build_turret() -> void:
	_turret = TURRET_SCENE.instantiate()
	_turret.position = TURRET_MOUNT
	model.add_child(_turret)
	_barrel = BARREL_SCENE.instantiate()
	_barrel.position = BARREL_MOUNT
	_turret.add_child(_barrel)
	_dressed._dress(_turret)
	_muzzle_light = OmniLight3D.new()
	_muzzle_light.light_color = Color(1.0, 0.45, 0.35)
	_muzzle_light.omni_range = 4.0
	_muzzle_light.light_energy = 0.0
	_muzzle_light.position = BARREL_TIP
	_barrel.add_child(_muzzle_light)
	_muzzle_flash = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.24
	ball.height = 0.48
	ball.radial_segments = 6
	ball.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.6, 0.45)
	ball.material = mat
	_muzzle_flash.mesh = ball
	_muzzle_flash.position = BARREL_TIP + Vector3(-0.1, 0, 0)
	_muzzle_flash.visible = false
	_barrel.add_child(_muzzle_flash)
	# A red targeting eye on the housing, so the turret reads against the dark tunnel.
	var eye := MeshInstance3D.new()
	var eye_box := BoxMesh.new()
	eye_box.size = Vector3(0.06, 0.1, 0.22)
	var eye_mat := StandardMaterial3D.new()
	eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye_mat.albedo_color = Color(1.0, 0.2, 0.15)
	eye_box.material = eye_mat
	eye.mesh = eye_box
	eye.name = "TurretEye"
	eye.position = Vector3(-0.47, 0.42, 0.0)
	_turret.add_child(eye)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.3, 0.25)
	glow.omni_range = 1.6
	glow.light_energy = 1.2
	glow.position = Vector3(-0.8, 0.6, 0.4)
	_turret.add_child(glow)


func _aim_turret(delta: float) -> void:
	if not is_instance_valid(_turret):
		return
	_muzzle_time = maxf(_muzzle_time - delta, 0.0)
	if _muzzle_flash:
		_muzzle_flash.visible = _muzzle_time > 0.0
		_muzzle_light.light_energy = 4.0 * _muzzle_time / 0.12
	var t := _target()
	if t == null or not turret_alive or mode in [Mode.CRASH, Mode.WRECK]:
		return
	var aim := _to_3d(t.global_position + Vector2(0, -28))
	var from := _turret.global_position
	var d := aim - from
	var yaw := atan2(d.z, -d.x)
	var rot := _turret.global_rotation
	rot.y = lerp_angle(rot.y, yaw, minf(1.0, delta * 6.0))
	_turret.global_rotation = Vector3(0.0, rot.y, 0.0)
	if is_instance_valid(_barrel):
		var elevation := atan2(d.y, Vector2(d.x, d.z).length())
		_barrel.rotation.z = lerpf(_barrel.rotation.z, clampf(-elevation, -0.3, 0.7), minf(1.0, delta * 6.0))


func _to_3d(p: Vector2) -> Vector3:
	return Vector3(p.x / PX_PER_M, -p.y / PX_PER_M, 0.0)


func _to_2d(p: Vector3) -> Vector2:
	return Vector2(p.x * PX_PER_M, -p.y * PX_PER_M)


## Where shots leave the barrel, on the gameplay plane.
func muzzle_point() -> Vector2:
	if is_instance_valid(_barrel):
		return _to_2d(_barrel.global_transform * BARREL_TIP)
	return global_position + turret_local()


## Where the turret sits, on the gameplay plane.
func turret_point() -> Vector2:
	if is_instance_valid(_turret):
		return _to_2d(_turret.global_position + Vector3(0, 0.25, 0))
	return global_position + turret_local()


## The cut barrel falls off as a rigid body (Jolt) and leaves a stump.
func _drop_barrel(physical: bool) -> void:
	if not is_instance_valid(_barrel):
		return
	if physical and set_root:
		var body := RigidBody3D.new()
		body.name = "TurretBarrel"
		var xf := _barrel.global_transform
		var piece := BARREL_SCENE.instantiate()
		body.add_child(piece)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.08, 0.18, 0.18)
		shape.shape = box
		shape.position = Vector3(-0.54, 0, 0)
		body.add_child(shape)
		body.mass = 2.0
		set_root.add_child(body)
		body.global_transform = xf
		_dressed._dress(body)
		body.linear_velocity = Vector3(randf_range(-1.5, 1.5), 3.5, 1.5)
		body.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), 8.0)
		get_tree().create_timer(10.0, false).timeout.connect(body.queue_free)
	_barrel.queue_free()
	_barrel = null


func _exit_tree() -> void:
	if is_instance_valid(model):
		model.queue_free()


func _build_roof() -> void:
	_roof = AnimatableBody2D.new()
	_roof.collision_layer = LAYER_PLATFORM
	_roof.collision_mask = 0
	_roof.sync_to_physics = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(LENGTH - 16.0, 8.0)
	shape.shape = rect
	shape.one_way_collision = true
	shape.position = Vector2(0, -HEIGHT + 8.0)
	_roof.add_child(shape)
	add_child(_roof)


func _build_hurtbox() -> void:
	_hurtbox = Hurtbox.new()
	_hurtbox.collision_layer = Combat.LAYER_ENEMY_HURTBOX
	_hurtbox.collision_mask = 0
	_hurtbox.monitoring = false
	_hurt_shape = CollisionShape2D.new()
	_hurtbox.add_child(_hurt_shape)
	add_child(_hurtbox)
	_place_projector()


## The dome's outline around its own centre (the projector's foot on the
## roof), flat side down. Used for both the hurtbox and the drawing, so what
## you see is what you hit.
static func dome_polygon(radius := DOME_RADIUS) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in DOME_SEGMENTS + 1:
		var a := PI + PI * float(i) / float(DOME_SEGMENTS)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	return pts


## Swap the hurtbox between the whole dome (field up) and the bare projector.
func _update_hurt_shape() -> void:
	if not is_instance_valid(_hurt_shape):
		return
	if field_up == _shape_dome and _hurt_shape.shape != null:
		return
	_shape_dome = field_up
	if field_up:
		var poly := ConvexPolygonShape2D.new()
		poly.points = dome_polygon()
		_hurt_shape.shape = poly
		_hurt_shape.position = Vector2.ZERO
	else:
		var rect := RectangleShape2D.new()
		rect.size = PROJECTOR_SIZE
		_hurt_shape.shape = rect
		_hurt_shape.position = Vector2(0, -PROJECTOR_SIZE.y / 2.0)


## The hurtbox in level coordinates, as a polygon (for tests and debug draw).
func hurt_polygon() -> PackedVector2Array:
	var out := PackedVector2Array()
	if not is_instance_valid(_hurt_shape) or _hurt_shape.shape == null:
		return out
	var xf := _hurt_shape.global_transform
	if _hurt_shape.shape is ConvexPolygonShape2D:
		for p in (_hurt_shape.shape as ConvexPolygonShape2D).points:
			out.append(xf * p)
	else:
		var r := (_hurt_shape.shape as RectangleShape2D).size / 2.0
		for p in [Vector2(-r.x, -r.y), Vector2(r.x, -r.y), Vector2(r.x, r.y), Vector2(-r.x, r.y)]:
			out.append(xf * p)
	return out


## Cyan wash on the floor under the grav pods.
func _build_grav_light() -> void:
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 32
	_grav_light = PointLight2D.new()
	_grav_light.name = "GravGlow"
	_grav_light.texture = tex
	_grav_light.texture_scale = 2.4
	_grav_light.color = Color(0.35, 0.95, 1.0)
	_grav_light.energy = 0.7
	_grav_light.position = Vector2(0, -4)
	add_child(_grav_light)


## Local x of each grav pod (front pod first).
func pod_xs() -> Array[float]:
	var out: Array[float] = []
	for px in POD_X:
		out.append(dir * (LENGTH / 2.0 - px))
	return out


## How hard the grav field is pushing, 0..1 (flares on rev and ram).
func grav_power() -> float:
	match mode:
		Mode.OFF, Mode.WRECK:
			return 0.0
		Mode.CRASH:
			return clampf(1.0 - _t / 1.2, 0.0, 1.0) * (0.5 + 0.5 * float(int(_t * 14.0) % 2))
		Mode.REV, Mode.RAM:
			return 1.0
		Mode.STUNNED:
			return 0.35 + 0.25 * float(int(_t * 9.0) % 2)
	return 0.6


func _build_light_2d() -> void:
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 64
	_light_2d = PointLight2D.new()
	_light_2d.texture = tex
	_light_2d.texture_scale = 3.0
	_light_2d.color = Color(0.9, 0.95, 1.0)
	_light_2d.energy = 0.9
	add_child(_light_2d)


## The projector's foot sits on the front half of the roof, where the kit
## model has its violet gem (30% back from the nose). The dome rests here.
func _projector_local() -> Vector2:
	return Vector2(dir * LENGTH * 0.2, -HEIGHT)


## The roof turret, just behind the middle.
func turret_local() -> Vector2:
	return Vector2(-dir * LENGTH * 0.05, -HEIGHT - 10.0)


func _place_projector() -> void:
	_hurtbox.position = _projector_local()
	_update_hurt_shape()
	if _light_2d:
		_light_2d.position = Vector2(dir * (LENGTH / 2.0 + 90.0), -24)


func start(from_x: float, stop_x: float, floor_y: float) -> void:
	global_position = Vector2(from_x, floor_y)
	_floor = floor_y
	_arrive_x = stop_x
	dir = -1 if stop_x < from_x else 1
	_place_projector()
	_enter(Mode.ARRIVE)


## Down on the track at x, facing the hero, for a scene. It glides there even
## while the scene holds everything else still.
func stand_at(x: float, seconds := 0.5) -> void:
	_enter(Mode.CRUISE)
	_cruise_target = x
	dir = -1
	_place_projector()
	var from := global_position
	var glide := func(k: float) -> void:
		global_position = from.lerp(Vector2(x, _floor), k)
		_sync_model()
		queue_redraw()
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)  # carries on while this node is switched off
	t.tween_method(glide, 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)


## Already beaten: park the wreck where the layout says.
func park_wreck(center_x: float, floor_y: float) -> void:
	global_position = Vector2(center_x, floor_y)
	dir = -1
	_depth = wreck_depth
	turret_alive = false
	_drop_barrel(false)
	field_up = false
	projector_hp = 0
	_place_projector()
	_hurtbox.queue_free()
	_roof.queue_free()
	_enter(Mode.WRECK)
	_sync_model()


func _physics_process(delta: float) -> void:
	_t += delta
	_flash = maxf(_flash - delta * 4.0, 0.0)
	if not field_up and mode not in [Mode.CRASH, Mode.WRECK]:
		_field_timer -= delta
		if _field_timer <= 0.0 and mode != Mode.STUNNED:
			field_up = true
	_update_hurt_shape()
	if _grav_light:
		_grav_light.position.x = 0.0
		_grav_light.energy = 0.25 + 0.9 * grav_power() + 0.06 * sin(_t * 17.0)
	_aim_turret(delta)
	if not turret_alive and mode not in [Mode.OFF, Mode.WRECK] and randf() < 0.08:
		GameFeel.spark(get_parent(), turret_point(), Color(1, 0.7, 0.4), 2)
	if held and mode == Mode.CRUISE:
		_t = 0.0
		_sync_model()
		queue_redraw()
		return
	match mode:
		Mode.ARRIVE:
			_drive_to(_arrive_x, cruise_speed * 2.2, delta)
			_contact_hits(18, Vector2(220, -200))
			if is_equal_approx(global_position.x, _arrive_x):
				GameFeel.shake(2.0)
				deploy_trooper.emit(_back_point())
				deploy_trooper.emit(_back_point() + Vector2(-dir * 30, 0))
				_enter(Mode.CRUISE)
		Mode.CRUISE:
			_drive_to(_cruise_target, cruise_speed, delta)
			_turret_fire_tick(delta)
			if _t > (3.0 if turret_alive else 1.7):
				_enter(Mode.REV if turret_alive or _slammed else Mode.SLAM)
		Mode.REV:
			_headlight_flash()
			if _t > (0.95 if turret_alive else 0.75):
				_hit_this_ram.clear()
				_enter(Mode.RAM)
		Mode.RAM:
			var end_x := min_x if dir < 0 else max_x
			_drive_to(end_x, ram_speed, delta)
			_contact_hits(24, Vector2(300, -260))
			if is_equal_approx(global_position.x, end_x):
				Sfx.play(&"van_impact")
				GameFeel.shake(5.0, 0.35)
				GameFeel.hitstop(0.08)
				AttackFx.impact(get_parent(), global_position + Vector2(dir * LENGTH / 2.0, -30), Color(1, 0.8, 0.4), 36)
				field_up = false
				_field_timer = field_down_time
				_rams += 1
				_enter(Mode.STUNNED)
		Mode.STUNNED:
			if int(_t * 10.0) % 3 == 0:
				GameFeel.spark(get_parent(), global_position + Vector2(randf_range(-80, 80), -HEIGHT), Color(0.6, 0.9, 1), 2)
			if not turret_alive and _rams % 2 == 1:
				# Straight back the other way, the dome only down for a moment.
				if _t > 0.9:
					dir = -dir
					_enter(Mode.REV)
			elif _t > 2.2:
				_slammed = false
				dir = -dir  # turn around on the rail for the next pass
				_place_projector()
				if _rams % 2 == 0:
					deploy_trooper.emit(_back_point())
				_enter(Mode.CRUISE)
		Mode.SLAM:
			_grav_slam(delta)
		Mode.CRASH:
			var k := clampf(_t / 1.4, 0.0, 1.0)
			global_position = _crash_from.lerp(_crash_to, 1.0 - pow(1.0 - k, 2.0))
			_depth = wreck_depth * smoothstep(0.15, 1.0, k)
			if int(_t * 20.0) % 2 == 0:
				GameFeel.spark(get_parent(), global_position + Vector2(randf_range(-80, 80), -randf_range(0, HEIGHT)), Color(1, 0.6, 0.2), 3)
			if k >= 1.0:
				Sfx.play(&"van_impact")
				GameFeel.shake(6.0, 0.4)
				_enter(Mode.WRECK)
		Mode.WRECK:
			if _headlight:
				_headlight.light_energy = 0.9 + 0.2 * sin(_t * 9.0) * (1.0 if int(_t * 3.0) % 5 == 0 else 0.0)
	_sync_model()
	queue_redraw()


func _enter(m: Mode) -> void:
	mode = m
	_t = 0.0
	if m == Mode.WRECK:
		_use_wreck_model()
	if m == Mode.CRUISE:
		_cruise_target = randf_range(min_x + 60.0, max_x - 60.0)
		dir = 1 if _cruise_target > global_position.x else -1
		_place_projector()
	elif m == Mode.REV:
		Sfx.play(&"van_rev")
		var t := _target()
		if t:
			dir = 1 if t.global_position.x > global_position.x else -1
			_place_projector()


## Up off the pods, a beat in the air, and down.
func _grav_slam(delta: float) -> void:
	if _t < 0.8:
		global_position.y = _floor - 46.0 * ease(_t / 0.8, 0.4)
		if int(_t * 12.0) % 3 == 0:
			GameFeel.shake(1.0, 0.05)
	elif _t < 1.05:
		pass
	elif global_position.y < _floor:
		_hit_this_ram.clear()
		global_position.y = minf(global_position.y + 620.0 * delta, _floor)
		if global_position.y >= _floor:
			_slammed = true
			_contact_hits(22, Vector2(200, -240))
			Sfx.play(&"van_impact")
			GameFeel.shake(6.0, 0.35)
			for side in [-1, 1]:
				Bolt.fire(get_parent(), Vector2(global_position.x + side * (LENGTH / 2.0 + 10.0), _floor), Vector2(side * 260.0, 0), {
					"ground": true, "size": Vector2(26, 32), "damage": 15, "life": 3.0, "color": Color(0.45, 0.97, 1.0),
					"knockback": Vector2(160, -220), "launches": true, "bite": bite, "sfx": &"shock_slam" if side == 1 else &"",
				})
	elif _t > 1.7:
		_enter(Mode.CRUISE)


func _drive_to(x: float, speed: float, delta: float) -> void:
	global_position.x = move_toward(global_position.x, x, speed * delta)


func _target() -> Node2D:
	for h in get_tree().get_nodes_in_group(&"hero"):
		if h is HeroController and h.state != HeroController.State.DEAD:
			return h
	return null


func _back_point() -> Vector2:
	return global_position + Vector2(-dir * (LENGTH / 2.0 + 14.0), 0)


func _contact_hits(damage: int, knock: Vector2) -> void:
	var rect := Rect2(global_position + Vector2(-LENGTH / 2.0, -HEIGHT + 8.0), Vector2(LENGTH, HEIGHT - 8.0))
	for box in Combat.query(get_world_2d(), rect, Combat.LAYER_HERO_HURTBOX, _hit_this_ram):
		_hit_this_ram.append(box)
		var hit := HitInfo.new()
		hit.damage = damage
		hit.bite = bite
		hit.knockback = Vector2(knock.x * dir, knock.y)
		hit.launches = true
		hit.hitstun = 0.5
		hit.hitstop = 0.1
		hit.shake = 4.0
		hit.facing = dir
		if box.receive(hit):
			GameFeel.hitstop(0.1)
			GameFeel.shake(4.0)
			AttackFx.impact(get_parent(), box.global_position + Vector2(0, -24), Color(1, 0.8, 0.45), float(damage), dir)


func _turret_fire_tick(delta: float) -> void:
	if not turret_alive:
		return
	_shot_timer -= delta
	var t := _target()
	if _shot_timer <= 0.0 and t:
		_shot_timer = 2.2
		for i in 3:
			_fire_turret_shot.call_deferred(t, i * 0.18)


func _fire_turret_shot(t: Node2D, delay: float) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay, false).timeout
	if not is_inside_tree() or not turret_alive or not is_instance_valid(t):
		return
	var muzzle := muzzle_point()
	var aim := (t.global_position + Vector2(0, -26) - muzzle).normalized()
	Bolt.fire(get_parent(), muzzle, aim * 210.0, {"damage": 7, "bite": bite, "color": Color(1, 0.4, 0.35), "sfx": &"turret_fire"})
	_muzzle_time = 0.12


func _headlight_flash() -> void:
	var on := int(_t * 12.0) % 2 == 0
	_light_2d.energy = 2.2 if on else 0.6
	if _headlight:
		_headlight.light_energy = 4.0 if on else 1.0
	if int(_t * 12.0) % 4 == 0:
		GameFeel.shake(1.0, 0.05)


## Sakura's Wave from the catwalk: the turret's rifle is cut in half.
func cut_turret() -> void:
	if not turret_alive:
		return
	turret_alive = false
	var at := turret_point()
	_drop_barrel(true)
	Sfx.play(&"turret_cut")
	AttackFx.impact(get_parent(), at, Color(1, 0.55, 0.8), 40)
	GameFeel.shake(2.5)
	turret_cut.emit()


## Already without its turret (the fight starts again after Sakura's arrival).
func start_without_turret() -> void:
	turret_alive = false
	_drop_barrel(false)


func take_hit(hit: HitInfo) -> bool:
	if mode in [Mode.OFF, Mode.ARRIVE, Mode.CRASH, Mode.WRECK]:
		return false
	var at := global_position + _projector_local() + Vector2(0, -PROJECTOR_SIZE.y * 0.6)
	if field_up:
		if hit.breaks_aegis:
			field_up = false
			_field_timer = field_down_time
			Sfx.play(&"aegis_break")
			AttackFx.impact(get_parent(), at, Enemy.AEGIS_COLOR, 30)
			GameFeel.shake(3.0)
			GameFeel.hitstop(0.1)
		else:
			Sfx.play(&"enemy_block")
			AttackFx.guard_impact(get_parent(), at, Enemy.AEGIS_COLOR, 6)
		_flash = 1.0
		if not hit.is_super:
			return true
	# A super goes through the dome, but never takes more than a third.
	var damage := mini(hit.damage, projector_max / 3) if hit.is_super else hit.damage
	projector_hp = maxi(projector_hp - damage, 0)
	_flash = 1.0
	GameFeel.damage_number(get_parent(), at + Vector2(0, -20), damage)
	Enemy.play_hit_sound(hit)
	hp_changed.emit(projector_hp, projector_max)
	if projector_hp <= 0:
		_destroyed()
	return true


func _destroyed() -> void:
	Sfx.play(&"van_destroyed")
	AttackFx.impact(get_parent(), global_position + _projector_local() + Vector2(0, -PROJECTOR_SIZE.y * 0.6), Color(0.8, 0.5, 1.0), 60)
	GameFeel.shake(6.0, 0.5)
	GameFeel.hitstop(0.2)
	turret_alive = false
	_hurtbox.queue_free()
	_roof.queue_free()
	projector_destroyed.emit()


## Lurch into the wreck position (centre x, facing left) and stop for good.
func crash_to(center_x: float) -> void:
	_crash_from = global_position
	_crash_to = Vector2(center_x, _floor)
	dir = -1
	_place_projector()
	Sfx.play(&"van_crash")
	_enter(Mode.CRASH)


## Grav pods die: swap the body for the grounded wreck (turret pieces stay).
func _use_wreck_model() -> void:
	if not is_instance_valid(_dressed) or not is_instance_valid(body_model):
		return
	if body_model.scene_file_path == WRECK_SCENE.resource_path:
		return
	var wreck := WRECK_SCENE.instantiate()
	wreck.name = "WreckBody"
	_dressed.add_child(wreck)
	_dressed._dress(wreck)
	body_model.queue_free()
	body_model = wreck


## The body's hover bob (m) right now.
func hover_offset() -> float:
	return BOB_HEIGHT * sin(_t_total() * BOB_SPEED)


func _t_total() -> float:
	return float(Engine.get_physics_frames()) / float(Engine.physics_ticks_per_second)


func _sync_model() -> void:
	if not is_instance_valid(model):
		return
	# The kit van's front is at its local x = 0 and it runs +x for 4.5 m.
	var front_x := global_position.x + dir * LENGTH / 2.0
	model.position = Vector3(front_x / PX_PER_M, -global_position.y / PX_PER_M, -_depth)
	model.rotation = Vector3(0.0, 0.0 if dir < 0 else PI, 0.0)
	if mode == Mode.WRECK or mode == Mode.CRASH:
		model.rotation.z = deg_to_rad(-2.0)
	if mode == Mode.STUNNED:
		model.position.y += sin(_t * 40.0) * 0.01
	elif mode not in [Mode.OFF, Mode.WRECK, Mode.CRASH]:
		# Floating on the grav pods: a slow bob, nose dipping into a ram.
		model.position.y += hover_offset()
		if mode == Mode.RAM or mode == Mode.REV:
			model.rotation.z = deg_to_rad(1.5) * (1.0 if mode == Mode.RAM else sin(_t * 30.0) * 0.5)
	if _headlight:
		_headlight.position = Vector3(-1.2, 0.7, -0.6)


func _draw() -> void:
	if mode in [Mode.OFF, Mode.CRASH, Mode.WRECK]:
		return
	_draw_grav_field()
	var p := _projector_local()
	if field_up:
		_draw_dome(p)
	elif mode != Mode.STUNNED or int(_t * 8.0) % 2 == 0:
		draw_circle(p + Vector2(0, -PROJECTOR_SIZE.y * 0.65), 5.0 + 2.0 * sin(_t * 12.0), Color(0.8, 0.5, 1.0, 0.8 + 0.2 * _flash))
	if Combat.debug_draw:
		var poly := hurt_polygon()
		for i in poly.size():
			draw_line(poly[i] - global_position, poly[(i + 1) % poly.size()] - global_position, Color(1, 0.3, 0.3, 0.8))
	if mode == Mode.REV:
		# Telegraph: headlight glare on the ground ahead.
		var x0 := dir * LENGTH / 2.0
		draw_rect(Rect2(Vector2(minf(x0, x0 + dir * 200.0), -3), Vector2(200, 3)), Color(1, 1, 0.8, 0.3 + 0.3 * float(int(_t * 12.0) % 2)))


## The Aegis dome, drawn from the same outline as its hurtbox: a faint fill,
## a bright rim and hex cells that ripple when it's struck.
func _draw_dome(p: Vector2) -> void:
	var a := 0.3 + 0.5 * _flash + 0.08 * sin(_t * 6.0)
	var rim := dome_polygon()
	var fill := PackedVector2Array()
	for q in rim:
		fill.append(p + q)
	draw_colored_polygon(fill, Color(Enemy.AEGIS_COLOR, 0.07 + 0.15 * _flash))
	draw_polyline(fill, Color(Enemy.AEGIS_COLOR, a), 2.0)
	var inner := dome_polygon(DOME_RADIUS - 5.0)
	for i in range(0, inner.size(), 2):
		draw_arc(p + inner[i], 3.0, 0.0, TAU, 6, Color(Enemy.AEGIS_COLOR, a * 0.6), 1.0)
	draw_line(p + Vector2(-DOME_RADIUS, 0), p + Vector2(DOME_RADIUS, 0), Color(Enemy.AEGIS_COLOR, a * 0.8), 1.0)


## The lift field under the grav pods: a faint cyan column from each pod to
## the floor with bands rippling down it, and thruster exhaust off the back
## when it revs and rams.
func _draw_grav_field() -> void:
	var power := grav_power()
	if power <= 0.0:
		return
	var tt := _t_total()
	var pod_y := -POD_BOTTOM - hover_offset() * PX_PER_M
	for i in pod_xs().size():
		var x: float = pod_xs()[i]
		var col := PackedVector2Array([Vector2(x - 15, pod_y), Vector2(x + 15, pod_y), Vector2(x + 22, 0), Vector2(x - 22, 0)])
		draw_colored_polygon(col, Color(0.45, 0.97, 1.0, 0.1 + 0.12 * power))
		for k in 3:
			var ph := fmod(tt * 2.2 + float(k) / 3.0 + float(i) * 0.37, 1.0)
			var y := lerpf(pod_y, -1.0, ph)
			var w := lerpf(30.0, 44.0, ph)
			draw_line(Vector2(x - w / 2.0, y), Vector2(x + w / 2.0, y), Color(0.6, 1.0, 1.0, power * (1.0 - ph * 0.6)), 1.0)
		draw_line(Vector2(x - 24.0, -1.0), Vector2(x + 24.0, -1.0), Color(0.45, 0.97, 1.0, 0.5 * power), 2.0)
	if mode == Mode.REV or mode == Mode.RAM:
		var back := -dir * (LENGTH / 2.0 + 10.0)
		var length := 34.0 if mode == Mode.RAM else 14.0 + 8.0 * float(int(_t * 20.0) % 2)
		for ty in [-36.0, -30.0]:
			var y: float = ty - hover_offset() * PX_PER_M
			draw_line(Vector2(back, y), Vector2(back - dir * length, y), Color(0.6, 1.0, 1.0, 0.85), 3.0)
			draw_line(Vector2(back, y), Vector2(back - dir * length * 1.6, y), Color(0.35, 0.95, 1.0, 0.35), 1.0)
