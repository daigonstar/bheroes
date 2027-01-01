class_name HubStairwell
extends Node2D
## Smooth switchback stairwell controller for the bunker hub.
## Stand at the bottom, mid-landing, or top and hold Up/Down to walk along the
## exact 3D switchback flight; walking Left/Right without Up/Down passes straight
## past without snagging, and Jump dismounts mid-climb.

const ENTRY_REACH := 48.0
const ENTRY_Y_TOL := 12.0
const PROMPT_HEIGHT := 88.0
const CAMERA_DISTANCE := 12.0
## How far back (in metres) the two flights and the floor behind the gap are, as
## drawn by build_hub.py. People step back that far, so their feet meet the steps.
const LOWER_DEPTH := 1.5
const UPPER_DEPTH := 0.55
const BEHIND_GAP := 1.3
## The gap in the upper floor that the stairs come up through, in pixels from the left.
const GAP := Vector2(982.0, 1120.0)
## Metres per second when stepping forwards or back.
const STEP_SPEED := 5.0
## The 3D layer (1 to 20) the stairs are also on, so a second camera can see only them.
const STAIRS_LAYER := 20

@export var climb_speed := 150.0

## True while the hero is walking on the stairwell.
var climbing := false

var _hub: SafehouseHub
var _hero: HeroController
var _progress := 0.0
var _lower_len := 1.0
var _total_len := 2.0
var _mid_t := 0.5
## Which entry zone the hero is currently standing in: -1 none, 0 bottom, 1 mid, 2 top.
var _zone := -1
var _depth := 0.0
## The near side of the stairs, seen by a second camera and laid over the hero.
var _near_view: SubViewport
var _near_camera: Camera3D
var _near_picture: Sprite2D


func _ready() -> void:
	z_index = 40
	_hub = get_parent() as SafehouseHub
	if _hub:
		_hero = _hub.get_node_or_null(^"Hero") as HeroController
		_recompute_lengths()
		_build_near_view()


## The hero is a flat picture on top of the whole 3D room, so nothing in the room
## can cover them by itself. This films the stairs once more, only as far back as
## the hero stands, and lays that over them: the near railing goes in front.
func _build_near_view() -> void:
	for mesh: MeshInstance3D in _hub.get_node(^"Set3D/Stairs").find_children("*", "MeshInstance3D", true, false):
		mesh.set_layer_mask_value(STAIRS_LAYER, true)
	_near_view = SubViewport.new()
	_near_view.transparent_bg = true
	_near_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_near_camera = Camera3D.new()
	_near_camera.cull_mask = 1 << (STAIRS_LAYER - 1)
	_near_camera.near = 0.5
	var air: Environment = (_hub.get_node(^"Set3D/WorldEnvironment") as WorldEnvironment).environment.duplicate()
	air.glow_enabled = false  # it would fill in the clear part of the picture
	_near_camera.environment = air
	_near_view.add_child(_near_camera)
	add_child(_near_view)
	_near_picture = Sprite2D.new()
	_near_picture.texture = _near_view.get_texture()
	_near_picture.z_as_relative = false
	_near_picture.z_index = 20  # over the hero, under the prompts
	_near_picture.visible = false
	var plain := CanvasItemMaterial.new()  # the 3D lamps have lit it already
	plain.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_near_picture.material = plain
	add_child(_near_picture)


func _update_near_view(middle: Vector2) -> void:
	var on := _depth > 0.01
	_near_picture.visible = on
	_near_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if not on:
		return
	var screen := get_viewport_rect().size
	var sharp := get_viewport().get_screen_transform().get_scale()
	_near_view.size = Vector2i((screen * sharp).round())
	_near_view.scaling_3d_scale = get_viewport().scaling_3d_scale
	_near_camera.global_transform = _hub.camera_3d.global_transform
	_near_camera.fov = _hub.camera_3d.fov
	_near_camera.far = CAMERA_DISTANCE + _depth
	_near_picture.global_position = middle
	_near_picture.scale = screen / Vector2(_near_view.size)


func _recompute_lengths() -> void:
	if _hub == null:
		return
	_lower_len = maxf(1.0, _hub.stairs_bottom.distance_to(_hub.stairs_mid))
	var upper_len := maxf(1.0, _hub.stairs_mid.distance_to(_hub.stairs_top))
	_total_len = _lower_len + upper_len
	_mid_t = _lower_len / _total_len


## Position along the switchback path for t in [0, 1] (0 = bottom, 1 = top).
func point_at(t: float) -> Vector2:
	var c := clampf(t, 0.0, 1.0)
	if c <= _mid_t:
		return _hub.stairs_bottom.lerp(_hub.stairs_mid, c / _mid_t)
	return _hub.stairs_mid.lerp(_hub.stairs_top, (c - _mid_t) / (1.0 - _mid_t))


## The prompt text currently shown to the player, or empty when none is active.
func active_prompt() -> String:
	match _zone:
		0:
			return "Upstairs"
		1:
			return "Stairs"
		2:
			return "Downstairs"
	return ""


func _physics_process(delta: float) -> void:
	if _hub == null or _hero == null:
		return
	if climbing:
		_step_climb(delta)
		return
	var prev_zone := _zone
	_zone = _detect_zone()
	if _zone != prev_zone:
		queue_redraw()
	if _zone < 0:
		return
	var up := _hero.input.is_held(&"move_up")
	var down := _hero.input.is_held(&"move_down") and not _hero.input.is_held(&"jump")
	if _zone == 0 and up:
		_engage(0.0)
		_step_climb(delta)
	elif _zone == 2 and down:
		_engage(1.0)
		_step_climb(delta)
	elif _zone == 1 and (up or down):
		_engage(_mid_t)
		_step_climb(delta)


func _detect_zone() -> int:
	if not _hub.is_free() or _hub.station != null:
		return -1
	if _hero.state != HeroController.State.MOVE or not _hero.is_on_floor():
		return -1
	var p := _hero.global_position
	if absf(p.y - _hub.stairs_bottom.y) <= ENTRY_Y_TOL and absf(p.x - _hub.stairs_bottom.x) <= ENTRY_REACH:
		return 0
	if absf(p.y - _hub.stairs_mid.y) <= ENTRY_Y_TOL and absf(p.x - _hub.stairs_mid.x) <= ENTRY_REACH:
		return 1
	if absf(p.y - _hub.stairs_top.y) <= ENTRY_Y_TOL and absf(p.x - _hub.stairs_top.x) <= ENTRY_REACH:
		return 2
	return -1


func _process(delta: float) -> void:
	if _hub == null or _hero == null:
		return
	_depth = move_toward(_depth, _hero_depth(), STEP_SPEED * delta)
	# The same shift the 3D camera gives anything that far back.
	var middle := _hub.camera.get_screen_center_position()
	_hero.visual.position = (middle - _hero.global_position) * (_depth / (CAMERA_DISTANCE + _depth))
	_update_near_view(middle)


func _hero_depth() -> float:
	var p := _hero.global_position
	if climbing:
		if _progress <= 0.02 or _progress >= 0.98:
			return 0.0
		return LOWER_DEPTH if _progress < _mid_t else UPPER_DEPTH
	if p.y < _hub.stairs_top.y + 8.0 and p.x > GAP.x - 6.0 and p.x < GAP.y - 6.0:
		return BEHIND_GAP
	if _hero.is_on_floor() and absf(p.y - _hub.stairs_mid.y) < 4.0:
		return UPPER_DEPTH
	return 0.0


## How far back somebody using the stairs is at a point on them. `own` is how far
## back they stand otherwise, which they ease into over the last metre of floor.
func depth_at(p: Vector2, own: float) -> float:
	var up := _hub.stairs_bottom.y - p.y
	var half := _hub.stairs_bottom.y - _hub.stairs_mid.y
	if up < 1.0:
		return lerpf(LOWER_DEPTH, own, clampf(absf(p.x - _hub.stairs_bottom.x) / 40.0, 0.0, 1.0))
	if up > half * 2.0 - 1.0:
		return lerpf(UPPER_DEPTH, own, clampf(absf(p.x - _hub.stairs_top.x) / 40.0, 0.0, 1.0))
	return lerpf(LOWER_DEPTH, UPPER_DEPTH, clampf((up - half + 8.0) / 16.0, 0.0, 1.0))


func _engage(start_t: float) -> void:
	_recompute_lengths()
	climbing = true
	_progress = start_t
	_zone = -1
	queue_redraw()
	_hero.set_physics_process(false)
	_hero.velocity = Vector2.ZERO
	_hero.global_position = point_at(_progress)


func _step_climb(delta: float) -> void:
	if not _hub.is_free():
		_dismount(false)
		return
	if _hero.input.just_pressed(&"jump"):
		_dismount(true)
		return
	var dir := 0.0
	var used_vertical := false
	if _hero.input.is_held(&"move_up"):
		dir = 1.0
		used_vertical = true
	elif _hero.input.is_held(&"move_down"):
		dir = -1.0
		used_vertical = true
	else:
		var axis := _hero.input.move_axis()
		if absf(axis) > 0.2:
			# Lower flight climbs left, upper flight climbs right.
			dir = (-1.0 if _progress < _mid_t else 1.0) * signf(axis)

	var prev := _progress
	if dir != 0.0:
		var next := clampf(_progress + dir * climb_speed * delta / _total_len, 0.0, 1.0)
		# Horizontal-only input stops at the mid-landing turn so holding Left/Right never oscillates.
		if not used_vertical and ((prev < _mid_t and next > _mid_t) or (prev > _mid_t and next < _mid_t)):
			next = _mid_t
		_progress = next
		_hero.global_position = point_at(_progress)
		var seg_dx := (_hub.stairs_mid.x - _hub.stairs_bottom.x) if _progress < _mid_t else (_hub.stairs_top.x - _hub.stairs_mid.x)
		_hero.facing = 1 if (seg_dx * dir) >= 0.0 else -1
		_hero.visual.scale.x = _hero.facing
		if _hero.sprite.animation != &"run" and _hero.has_anim(&"run"):
			_hero.sprite.play(&"run")
		SpriteSheet.keep_step(_hero.sprite, climb_speed)
	else:
		if _hero.sprite.animation != &"idle" and _hero.has_anim(&"idle"):
			_hero.sprite.play(&"idle")
		_hero.sprite.speed_scale = 1.0

	if dir > 0.0 and _progress >= 1.0:
		_hero.global_position = _hub.stairs_top
		_hero.facing = 1
		_hero.visual.scale.x = 1
		_dismount(false)
		return
	if dir < 0.0 and _progress <= 0.0:
		_hero.global_position = _hub.stairs_bottom
		_hero.facing = 1
		_hero.visual.scale.x = 1
		_dismount(false)
		return

	_hero.input.end_frame()


func _dismount(with_jump: bool) -> void:
	climbing = false
	_hero.sprite.speed_scale = 1.0
	_hero.set_physics_process(true)
	if with_jump:
		_hero.velocity = Vector2(_hero.input.move_axis() * _hero.hero.run_speed * 0.6, -_hero.hero.jump_velocity)
		if _hero.has_anim(&"rise"):
			_hero.sprite.play(&"rise")
		Sfx.play(&"jump")
	else:
		_hero.velocity = Vector2.ZERO
	_hero.input.end_frame()


func _draw() -> void:
	if Engine.is_editor_hint() or _zone < 0 or _hub == null:
		return
	var anchor := _hub.stairs_bottom if _zone == 0 else (_hub.stairs_mid if _zone == 1 else _hub.stairs_top)
	var label := active_prompt()
	var font := ThemeDB.get_project_theme().default_font
	var text_w := ceilf(font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x)
	var keys := 2 if _zone == 1 else 1
	var keys_w := keys * 14.0 + (2.0 if keys == 2 else 0.0)
	var w := 4.0 + keys_w + 4.0 + text_w + 6.0
	var box := Rect2(roundf(anchor.x - w * 0.5), roundf(anchor.y - PROMPT_HEIGHT - 10.0), w, 17.0)
	var c := Color(1, 0.78, 0.45)
	draw_rect(box, Color(0.04, 0.03, 0.07, 0.92))
	draw_rect(box, Color(c, 0.8), false, 1.0)
	var x := box.position.x + 4.0
	if _zone == 0 or _zone == 1:
		_draw_arrow_key(Rect2(x, box.position.y + 2.5, 14.0, 12.0), true)
		x += 16.0
	if _zone == 2 or _zone == 1:
		_draw_arrow_key(Rect2(x, box.position.y + 2.5, 14.0, 12.0), false)
		x += 16.0
	draw_string(font, Vector2(x + 2.0, box.position.y + 12.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 0.92, 0.75))


func _draw_arrow_key(key_rect: Rect2, up: bool) -> void:
	draw_rect(key_rect, Color(0.9, 0.85, 0.82))
	var dark := Color(0.04, 0.03, 0.07)
	if up:
		var tip := key_rect.position + Vector2(7.0, 2.0)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(3.5, 4.5), tip + Vector2(-3.5, 4.5)]), dark)
		draw_rect(Rect2(tip + Vector2(-1.0, 4.5), Vector2(2.0, 3.0)), dark)
	else:
		var tip := key_rect.position + Vector2(7.0, 10.0)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(3.5, -4.5), tip + Vector2(-3.5, -4.5)]), dark)
		draw_rect(Rect2(tip + Vector2(-1.0, -7.5), Vector2(2.0, 3.0)), dark)
