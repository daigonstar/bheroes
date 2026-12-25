@tool
class_name MemoryScene
extends Interactable
## A short scene played inside the game: the screen darkens, the camera moves
## to another place, people act out what somebody remembers, and it returns.
## This is the part any memory can share. The scene itself is a script that
## extends this one and fills in _play_out() (see dojo_memory.gd).
##
## It starts by itself the first time the hero walks up to it, and Up plays it
## again. A / Enter moves a line on; Esc / Start skips the lot.

## Remembers that it has been seen.
@export var mark_id: StringName = &""
## Said with the game still running, just before and just after.
@export var before := PackedStringArray()
@export var after := PackedStringArray()
## Used instead of the two above when Sakura is leading. Leave empty to share them.
@export var before_sakura := PackedStringArray()
@export var after_sakura := PackedStringArray()
## The middle of the floor where the memory happens (a Marker2D).
@export var place: NodePath
@export var light := Color(0.86, 0.72, 0.56)
@export var music: StringName = &""

signal finished

var playing := false

var _skip := false
var _level: CinderWardLevel
var _stage: Node2D
var _layer: CanvasLayer
var _black: ColorRect
var _tint: ColorRect
var _bars: Array[ColorRect] = []


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	var node := get_parent()
	while node and not node is CinderWardLevel:
		node = node.get_parent()
	_level = node as CinderWardLevel


func usable() -> bool:
	return not playing


func _process(delta: float) -> void:
	super(delta)
	if Engine.is_editor_hint():
		return
	if playing:
		if Input.is_action_just_pressed(&"pause"):
			_skip = true
	elif _hero and not Party.has_mark(mark_id) and _hero.is_on_floor() and _hero.state == HeroController.State.MOVE:
		play()


func _use() -> void:
	play()


## The whole thing, start to finish. Tests can await it.
func play(skip := false) -> void:
	if playing or _level == null:
		return
	playing = true
	_skip = skip
	Party.mark(mark_id)
	queue_redraw()
	var hero := _level.hero
	var held := hero.input
	hero.input = HeroInput.new()  # stands still: no buttons reach the hero
	hero.velocity.x = 0.0
	var menu := _level.get_node(^"UI/EquipMenu")
	menu.process_mode = Node.PROCESS_MODE_DISABLED  # Esc / Start skips instead
	StoryCaption.hush(get_tree(), true)
	StoryCaption.hold_chat(get_tree(), true)
	_build_overlay()
	var sakura := Party.lead and Party.lead.id == &"sakura"
	_set_bars(true)
	await say(before_sakura if sakura and not before_sakura.is_empty() else before)
	await fade(1.0, 0.9)

	var ambient := _level.ambient.color
	var hud := _level.get_node(^"UI/HUD") as Control
	hud.visible = false
	_stage = Node2D.new()
	_stage.global_position = (get_node(place) as Node2D).global_position
	_level.add_child(_stage)
	_level.camera.target = _stage
	_level.camera.look_ahead = 0.0
	var limits := [_level.camera.limit_left, _level.camera.limit_right]
	_level.camera.limit_left = int(_stage.global_position.x) - 320
	_level.camera.limit_right = int(_stage.global_position.x) + 320
	_level.camera.snap_to_target()
	_level.hold_light(light)
	if music != &"":
		Music.play(music, 1.0)

	await _play_out()

	await fade(1.0, 0.2 if _skip else 1.2)
	StoryCaption.hush(get_tree(), true)
	_stage.queue_free()
	_stage = null
	hud.visible = true
	_level.rain.visible = true
	_tint.color.a = 0.0
	_level.camera.target = hero
	_level.camera.look_ahead = 28.0
	_level.camera.limit_left = limits[0]
	_level.camera.limit_right = limits[1]
	_level.camera.snap_to_target()
	_level.hold_light(ambient)
	_back()
	if music != &"":
		Music.play(_level.side_area.music if _level.side_area and _level.side_area.music != &"" else _level.zone_music, 1.5)
	await fade(0.0, 0.3 if _skip else 1.2)
	await say(after_sakura if sakura and not after_sakura.is_empty() else after)
	_done()
	_set_bars(false)
	hero.input = held
	menu.process_mode = Node.PROCESS_MODE_ALWAYS
	StoryCaption.hold_chat(get_tree(), false)
	playing = false
	finished.emit()
	await get_tree().create_timer(0.4).timeout
	if is_instance_valid(_layer) and not playing:
		_layer.queue_free()


## What happens in the memory. Fill this in: add actors to the stage with
## actor(), then say(), wait() and fade() between the moves.
func _play_out() -> void:
	pass


## Back where the hero stands, with the picture still black: put anyone on stage
## who should be there for the After lines. _done() is when those are over.
func _back() -> void:
	pass


func _done() -> void:
	pass


# ------------------------------------------------------------------ building blocks

## Shows lines ("NAME: words") one after another and waits for them.
func say(lines: PackedStringArray) -> void:
	for line in StoryCaption.for_crew(lines, true):
		if _skip:
			return
		StoryCaption.say(get_tree(), [line])
		await get_tree().process_frame
		await get_tree().process_frame
		while StoryCaption.talking(get_tree()) and not _skip:
			if Input.is_action_just_pressed(&"ui_accept"):
				StoryCaption.next(get_tree())
			await get_tree().process_frame
	if _skip:
		StoryCaption.hush(get_tree(), true)


func wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0 and not _skip:
		await get_tree().process_frame
		left -= get_process_delta_time()


func fade(to: float, seconds: float) -> void:
	if _skip:
		seconds = minf(seconds, 0.15)
	var t := create_tween()
	t.tween_property(_black, ^"color:a", to, seconds)
	await t.finished


## Someone in the memory: a sprite on the memory's floor, x pixels from its middle.
func actor(sheet_path: String, x: float, anim: StringName, face_left := false) -> AnimatedSprite2D:
	var spr := AnimatedSprite2D.new()
	SpriteSheet.load_sheet(sheet_path).apply_to(spr)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.position = Vector2(x, 0)
	_stage.add_child(spr)
	face(spr, face_left)
	spr.play(anim)
	return spr


## Sprites are drawn from their feet, so turning one round also moves its picture across.
func face(spr: AnimatedSprite2D, left: bool) -> void:
	var tex := spr.sprite_frames.get_frame_texture(spr.sprite_frames.get_animation_names()[0], 0)
	spr.flip_h = left
	spr.offset.x = -(tex.get_width() + _anchor_x(spr)) if left else _anchor_x(spr)


func _anchor_x(spr: AnimatedSprite2D) -> float:
	if not spr.has_meta(&"anchor"):
		spr.set_meta(&"anchor", spr.offset.x)
	return spr.get_meta(&"anchor")


## A coloured wash over the picture: warm for a good day, red for the fire.
func wash(color: Color, seconds: float) -> void:
	create_tween().tween_property(_tint, ^"color", color, 0.05 if _skip else maxf(seconds, 0.05))


func _build_overlay() -> void:
	if is_instance_valid(_layer):
		_layer.queue_free()
	_layer = CanvasLayer.new()
	_layer.layer = 0  # over the world, under the caption box
	add_child(_layer)
	_tint = _rect(Rect2(0, 0, 640, 360), Color(1, 0.7, 0.4, 0.0))
	_black = _rect(Rect2(0, 0, 640, 360), Color(0, 0, 0, 0))
	_bars = [_rect(Rect2(0, -30, 640, 30), Color.BLACK), _rect(Rect2(0, 360, 640, 30), Color.BLACK)]


func _rect(r: Rect2, color: Color) -> ColorRect:
	var c := ColorRect.new()
	c.position = r.position
	c.size = r.size
	c.color = color
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(c)
	return c


## The black film bars at the top and bottom.
func _set_bars(on: bool) -> void:
	var t := create_tween().set_parallel()
	t.tween_property(_bars[0], ^"position:y", 0.0 if on else -30.0, 0.35)
	t.tween_property(_bars[1], ^"position:y", 330.0 if on else 360.0, 0.35)
