class_name StoryFilm
extends Control
## A short film in the middle of a StoryScene, for places that are nowhere near
## the hero: each FilmShot under this node is one shot, in its own 3D world.
## A StoryScene plays one with "@film name" (scenes/story/<name>.tscn).
## Esc / Start skips the film, and the scene carries on after it.
##
## To change a shot, open the scene, click its FilmShot and use the Inspector.
## To see what you changed: tools/godot/capture_film.gd saves a picture of every
## shot (see docs/dev/cutscenes.md).

const TITLE_FONT := preload("res://assets/fonts/BarlowCondensed-BoldItalic.ttf")
const TEXT_FONT := preload("res://assets/fonts/BarlowCondensed-Medium.ttf")
const FRAME := Vector2(640, 360)
const STATIC_TIME := 0.28
const PPM := 40.0

## The shot on screen.
var shot: FilmShot
var shots: Array[FilmShot] = []

var _view: SubViewport
var _screen: TextureRect
var _front: Control
var _world: Node3D
var _camera: Camera3D
var _moon: DirectionalLight3D
var _set: Ps1Set
var _set_place := ""
var _extras: Array[Node3D] = []
var _mover: Node3D
var _age := 0.0
var _noise := 0.0
var _dark := 1.0


func _ready() -> void:
	size = FRAME
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in get_children():
		if child is FilmShot:
			shots.append(child)
	# The lights in the stage behind don't shine on the film.
	var flat := CanvasItemMaterial.new()
	flat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X  # thin things far away don't break up
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_view.size = Vector2i(get_viewport().get_screen_transform().get_scale() * FRAME)
	add_child(_view)
	_world = Node3D.new()
	_view.add_child(_world)
	_camera = Camera3D.new()
	_camera.near = 0.5
	_camera.far = 700.0
	_world.add_child(_camera)
	_moon = DirectionalLight3D.new()
	_moon.rotation_degrees = Vector3(-34, -34, 0)
	_world.add_child(_moon)
	_screen = TextureRect.new()
	_screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_screen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_screen.size = FRAME
	_screen.pivot_offset = FRAME * 0.5
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.material = flat
	add_child(_screen)
	_front = Control.new()
	_front.size = FRAME
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.draw.connect(_draw_front)
	_front.material = flat
	add_child(_front)
	# The ward behind the film doesn't need drawing meanwhile.
	get_tree().root.disable_3d = true


func _exit_tree() -> void:
	get_tree().root.disable_3d = false


## All of it. The scene shows the lines and knows when somebody skips.
func play(scene: StoryScene) -> void:
	var before := Music.current
	for i in shots.size():
		if scene.skipped or not scene.playing:
			break
		await _show_shot(shots[i])
		if i + 1 < shots.size():
			_load_ahead(shots[i + 1])
		await scene.say(shots[i].lines, false)
		await scene.wait(shots[i].hold - _age)
	_noise = 0.0
	await _fade(1.0, 0.25 if scene.skipped else 0.9)
	var after := shots[-1].music if not shots.is_empty() and shots[-1].music != &"" else before
	Music.play(after, 1.5)


## One shot on its own, held at `age` seconds: for pictures of it.
func still(which: FilmShot, age: float) -> void:
	await _show_shot(which)
	_noise = 0.0
	_dark = 0.0
	_age = age


func _show_shot(next: FilmShot) -> void:
	_age = 0.0
	if next.static_cut:
		# The next place is put up behind the static.
		_noise = STATIC_TIME
		Sfx.play(&"static")
		await get_tree().process_frame
		await get_tree().process_frame
	shot = next
	if shot.silence:
		Music.stop(0.1)
	elif shot.music != &"":
		Music.play(shot.music, 0.8)
	if shot.picture:
		_screen.texture = shot.picture
		_dress("", null)
	else:
		_screen.texture = _view.get_texture()
		_dress(shot.place, shot)
	_age = 0.0
	_place_camera()
	# One frame for the new place to be drawn before anyone sees it.
	await get_tree().process_frame
	if shot.sound != &"":
		Sfx.play(shot.sound)
	if shot.fade_in > 0.0:
		_dark = 1.0
		_fade(0.0, shot.fade_in)
	else:
		_dark = 0.0


## Puts up the set, the people and whatever moves, and takes down the last ones.
func _dress(place: String, by: FilmShot) -> void:
	for node in _extras:
		node.queue_free()
	_extras.clear()
	_mover = null
	if place != _set_place:
		if _set:
			_set.queue_free()
			_set = null
		_set_place = place
		if place != "":
			_set = _make_set(place, by)
	if by == null:
		return
	_camera.environment = by.environment
	_camera.fov = by.field_of_view
	_moon.light_color = by.moon_color
	_moon.light_energy = by.moon_energy
	if by.mover != "":
		_mover = _make_set(by.mover, by)
		_extras.append(_mover)
	for entry in by.people:
		_put_person(entry, by.people_tint)


func _make_set(path: String, by: FilmShot) -> Ps1Set:
	var made := Ps1Set.new()
	made.own_textures = by.own_textures
	made.more_textures = by.more_textures
	made.steady = true
	made.light_energy_scale = by.light_energy_scale
	made.add_child((_fetch(path) as PackedScene).instantiate())
	_world.add_child(made)
	return made


## "sheet animation x y z [left]"
func _put_person(entry: String, tint: Color) -> void:
	var w := entry.split(" ", false)
	var path := StoryScene.sheet_path(w[0]) if w.size() >= 5 else ""
	if path == "":
		push_warning("%s: can't put '%s' in the picture (sheet animation x y z)" % [shot.name, entry])
		return
	var sheet := SpriteSheet.load_sheet(path)
	var spr := AnimatedSprite3D.new()
	spr.sprite_frames = sheet.frames
	spr.texture_filter = sheet.filter_3d()
	spr.centered = false
	spr.shaded = false
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	spr.pixel_size = 1.0 / PPM
	spr.modulate = tint
	spr.flip_h = w.has("left")
	var feet := sheet.anchor.x
	spr.offset = Vector2(feet - sheet.cell_size.x if spr.flip_h else -feet, sheet.anchor.y - sheet.cell_size.y)
	_world.add_child(spr)
	spr.position = Vector3(w[2].to_float(), w[3].to_float(), w[4].to_float())
	var anim := StringName(w[1])
	spr.play(anim if sheet.frames.has_animation(anim) else &"idle")
	spr.frame = _extras.size() % maxi(sheet.frames.get_frame_count(spr.animation), 1)  # nobody moves in step
	_extras.append(spr)


func _load_ahead(next: FilmShot) -> void:
	for path in next.files():
		if path != _set_place and not ResourceLoader.has_cached(path):
			ResourceLoader.load_threaded_request(path)


func _fetch(path: String) -> Resource:
	if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		return load(path)
	return ResourceLoader.load_threaded_get(path)


func _process(delta: float) -> void:
	_age += delta
	_noise = maxf(_noise - delta, 0.0)
	if shot:
		_place_camera()
	_front.queue_redraw()


func _place_camera() -> void:
	if shot.picture:
		_screen.scale = Vector2.ONE * (1.0 + 0.08 * clampf(_age / maxf(shot.seconds, 0.01), 0.0, 1.0))
		return
	_screen.scale = Vector2.ONE
	var at := shot.camera_at(_age)
	if not at[0].is_equal_approx(at[1]):
		_camera.look_at_from_position(at[0], at[1])
	if _mover:
		_mover.position = shot.mover_from.lerp(shot.mover_to, clampf(_age / maxf(shot.seconds, 0.01), 0.0, 1.0))


func _fade(to: float, seconds: float) -> void:
	var t := create_tween()
	t.tween_property(self, ^"_dark", to, seconds)
	await t.finished


# ------------------------------------------------------------------ over the picture

func _draw_front() -> void:
	if shot:
		if shot.rain:
			_draw_rain()
		if shot.street_camera:
			for y in range(0, 360, 3):
				_front.draw_rect(Rect2(0, y, 640, 1), Color(0.0, 0.04, 0.1, 0.26))
	_front.draw_rect(Rect2(Vector2.ZERO, FRAME), Color(0, 0, 0, _dark))
	if shot and shot.title != "" and _dark < 0.5:
		_draw_label()
	if _noise > 0.0:
		_draw_static()


func _draw_rain() -> void:
	for i in 70:
		var fall := fposmod(i * 0.618 + _age * (1.7 + 0.5 * fposmod(i * 0.37, 1.0)), 1.0)
		var at := Vector2(fposmod(i * 97.3, 700.0) - fall * 40.0, fall * 400.0 - 30.0)
		_front.draw_line(at, at + Vector2(-2.0, 13.0), Color(0.7, 0.76, 1.0, 0.2), 1.0)


func _draw_label() -> void:
	var a := clampf(_age * 3.0 - 0.3, 0.0, 1.0)
	var at := Vector2(24, 60)
	# Dark behind the words, thinning out to the right.
	var width := 40.0 + maxf(TITLE_FONT.get_string_size(shot.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x,
			TEXT_FONT.get_string_size(shot.status, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x)
	for x in range(0, int(width * 1.5), 4):
		_front.draw_rect(Rect2(x, at.y - 26, 4, 52), Color(0.02, 0.01, 0.05, 0.72 * a * clampf(1.5 - x / width, 0.0, 1.0)))
	_front.draw_rect(Rect2(at.x - 8, at.y - 20, 3, 40), Color(StoryCaption.COMM, a))
	for shift: Vector2 in [Vector2(1, 1), Vector2.ZERO]:
		var ink := Color(0, 0, 0, 0.8 * a) if shift else Color(1, 1, 1, a)
		_front.draw_string(TITLE_FONT, at + shift, shot.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, ink)
		ink = ink if shift else Color(StoryCaption.COMM, a)
		_front.draw_string(TEXT_FONT, at + shift + Vector2(0, 17), shot.status, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ink)


func _draw_static() -> void:
	_front.draw_rect(Rect2(Vector2.ZERO, FRAME), Color(0.04, 0.04, 0.07))
	for i in 260:
		var grey := randf_range(0.1, 0.62)
		_front.draw_rect(Rect2(randf_range(-40, 640), randi_range(0, 120) * 3, randf_range(8, 120), 2), Color(grey, grey, grey * 1.12, 0.7))
