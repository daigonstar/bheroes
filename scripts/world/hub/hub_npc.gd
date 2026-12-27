@tool
class_name HubNpc
extends Node2D
## Someone standing around in the hub. The sprite is drawn inside the 3D room
## at Depth metres behind the hero, so furniture in front covers it (the owner
## stands behind the counter) while its pixels stay the same size as the hero's.
##
## Art comes from assets/npcs/<sheet_id>/ (sheet.png + anims.json, the same
## format as heroes: tools/pack_hero_sheets.py makes both). Until that exists
## the first anims.json found in Stand-in is used, or else a plain silhouette.

@export var sheet_id: StringName = &""
@export var anim: StringName = &"idle":
	set(v):
		anim = v
		if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation(v):
			sprite.play(v)
## Things they do in turn while nobody's talking to them: rows of their sheet.
## Empty: just Anim, for ever.
@export var routine: PackedStringArray = []
## How many times each one plays before the next.
@export var routine_loops := 3
## Something they do once when you stop talking to them.
@export var after_talk: StringName = &""
## How far they stroll either way from where you put them, in pixels, whenever
## "walk" comes up in their Routine. 0: they stay put.
@export var walks := 0.0
@export var walk_speed := 22.0
## On for someone with a seat or station at home: first "walk" goes out into the
## room, the next "walk" comes back to their home spot and faces Flip again.
@export var stroll_back := false
## Metres behind the play plane. 0 is level with the hero.
@export var depth := 0.6
## Lifts the feet off the floor (metres), for someone sitting on a stool.
@export var lift := 0.0
@export var flip := false
## Colour of the room's light on them.
@export var tint := Color(0.85, 0.78, 0.74)
## They only show from this point in the story on: a mission's id, a mark or a
## quest. Empty: always there.
@export var appears_after: StringName = &""
## An anims.json to borrow until this character has a sheet.
@export_file("*.json") var stand_in := ""
## Which of its animations to borrow. One that loops keeps moving; any other
## holds its last frame.
@export var stand_in_anim: StringName = &"victory"
## The row they use while they're speaking.
@export var talk_anim: StringName = &"talk"

const PPM := 40.0
const CAMERA_DISTANCE := 12.0

## Not in the bunker today (HubVisit sets this).
var away := false:
	set(v):
		away = v
		_refresh()
## No After Talk for now (HubTalk sets this).
var quiet := false
var sprite: AnimatedSprite3D
var _borrowed := false
var _step := 0
var _loops := 0
var _talking := false
var _home_x := 0.0
var _heading := 1.0
var _away := false
var _anchor := Vector2.ZERO
var _cell := Vector2.ZERO


func _ready() -> void:
	queue_redraw()
	if Engine.is_editor_hint():
		return
	_home_x = position.x
	_heading = -1.0 if flip else 1.0
	set_process(appears_after != &"" or walks > 0.0)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or sprite == null:
		return
	if appears_after != &"":
		_refresh()
	if walks > 0.0 and not _talking and sprite.animation == &"walk":
		_stroll(delta)
	elif walks <= 0.0:
		set_process(not sprite.visible)


## Walks to one end of the beat, then turns round and does the next thing.
func _stroll(delta: float) -> void:
	if stroll_back:
		var target := _home_x if _away else _home_x + walks * _heading
		_face(target < position.x)
		position.x = move_toward(position.x, target, walk_speed * delta)
		if is_equal_approx(position.x, target):
			_away = not _away
			if not _away:
				_face(flip)
			_next()
		sprite.global_position.x = global_position.x / PPM
		return
	position.x += _heading * walk_speed * delta
	if (position.x - _home_x) * _heading >= walks:
		position.x = _home_x + walks * _heading
		_heading = -_heading
		_next()
	else:
		_face(_heading < 0.0)
	sprite.global_position.x = global_position.x / PPM


func _face(left: bool) -> void:
	sprite.flip_h = left
	var x := _cell.x - _anchor.x if left else _anchor.x
	sprite.offset = Vector2(-x, _anchor.y - _cell.y)


## Called by the hub with its Set3D node.
func build(set_3d: Node3D) -> void:
	sprite = AnimatedSprite3D.new()
	sprite.name = String(name)
	sprite.centered = false
	sprite.shaded = false
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.pixel_size = (CAMERA_DISTANCE + depth) / CAMERA_DISTANCE / PPM
	sprite.modulate = tint
	var anchor := Vector2.ZERO
	var cell := Vector2.ZERO
	var path := "res://assets/npcs/%s/anims.json" % sheet_id
	if not FileAccess.file_exists(path):
		path = stand_in
		_borrowed = true
	if path != "" and FileAccess.file_exists(path):
		var sheet := SpriteSheet.load_sheet(path)
		sprite.sprite_frames = sheet.frames
		sprite.texture_filter = sheet.filter_3d()
		anchor = sheet.anchor
		cell = Vector2(sheet.cell_size)
	else:
		sprite.sprite_frames = _silhouette()
		cell = Vector2(40, 76)
		anchor = Vector2(20, 76)
	_anchor = anchor
	_cell = cell
	_face(flip)
	sprite.process_mode = Node.PROCESS_MODE_ALWAYS  # keeps moving while a talk box pauses the game
	set_3d.add_child(sprite)
	sprite.global_position = Vector3(global_position.x / PPM, -global_position.y / PPM + lift, -depth)
	if not _borrowed or not sprite.sprite_frames.has_animation(stand_in_anim):
		_borrowed = false
		sprite.animation_looped.connect(_on_looped)
	sprite.animation_finished.connect(_carry_on)
	_carry_on()
	_refresh()


func _on_looped() -> void:
	_loops += 1
	var strolling := walks > 0.0 and sprite.animation == &"walk"
	if routine.is_empty() or _talking or strolling or _loops < routine_loops:
		return
	_next()


func _next() -> void:
	_step = (_step + 1) % routine.size()
	_carry_on()


## Back to what they were doing.
func _carry_on() -> void:
	_loops = 0
	var next := StringName(routine[_step]) if not routine.is_empty() else anim
	if _borrowed:
		next = stand_in_anim
	if _talking and sprite.sprite_frames.has_animation(talk_anim):
		next = talk_anim
	if not sprite.sprite_frames.has_animation(next):
		next = StringName(sprite.sprite_frames.get_animation_names()[0])
	if _borrowed and next == stand_in_anim and not sprite.sprite_frames.get_animation_loop(next):
		sprite.stop()
		sprite.animation = next
		sprite.frame = sprite.sprite_frames.get_frame_count(next) - 1
	else:
		sprite.play(next)


## Does one thing once (a row that doesn't loop), then carries on.
func act(what: StringName) -> void:
	if sprite and sprite.sprite_frames.has_animation(what):
		_loops = 0
		sprite.stop()
		sprite.play(what)


## Plays the "talk" row while they're speaking, if their sheet has one. Someone
## who strolls and can't talk (the cat) sits down to listen.
func talk(on: bool) -> void:
	if sprite and sprite.sprite_frames.has_animation(talk_anim):
		_talking = on
		if not on and not quiet and sprite.sprite_frames.has_animation(after_talk):
			act(after_talk)
		else:
			_carry_on()
	elif sprite and walks > 0.0 and sprite.sprite_frames.has_animation(&"sit"):
		_talking = on
		act(&"sit" if on or after_talk == &"" else after_talk)


## In a cutscene: moves their mouth while the line is theirs.
func speak(on: bool) -> void:
	if sprite and on != _talking:
		_talking = on
		_carry_on()


## In a cutscene: turns to look left or right.
func look(left: bool) -> void:
	if sprite:
		_face(left)


## In a cutscene: crosses the room to x, in pixels from the left, and stops
## there. Stop is asked on the way whether to give up. People whose sheet has no steps in it stay where they are.
func walk_to(x: float, speed: float, stop: Callable) -> void:
	var step := &"walk" if sprite.sprite_frames.has_animation(&"walk") else &"run"
	if not sprite.sprite_frames.has_animation(step):
		return
	_face(x < position.x)
	sprite.play(step)
	SpriteSheet.keep_step(sprite, speed)
	while is_inside_tree() and not stop.call() and not is_equal_approx(position.x, x):
		position.x = move_toward(position.x, x, speed * get_process_delta_time())
		sprite.global_position.x = global_position.x / PPM
		await get_tree().process_frame
	sprite.speed_scale = 1.0
	_carry_on()


## Puts them somewhere at once, facing the way they usually do there.
func place(x: float) -> void:
	position.x = x
	if sprite:
		sprite.pixel_size = (CAMERA_DISTANCE + depth) / CAMERA_DISTANCE / PPM
		sprite.global_position = Vector3(global_position.x / PPM, -global_position.y / PPM + lift, -depth)
		_face(flip)


func _refresh() -> void:
	if sprite:
		sprite.visible = here()


## Whether they're in the bunker at all just now.
func here() -> bool:
	return not away and Party.happened(appears_after)


## A dark person-shaped cut-out: clearly unfinished, but the right height.
func _silhouette() -> SpriteFrames:
	var img := Image.create(40, 76, false, Image.FORMAT_RGBA8)
	for y in 76:
		var half := 0.0
		if y >= 4 and y < 17:
			half = sqrt(maxf(0.0, 42.0 - pow(y - 10.5, 2)))
		elif y >= 17 and y < 21:
			half = 3.0
		elif y >= 21 and y < 48:
			half = 10.0 - (y - 21) * 0.08
		elif y >= 48:
			half = 9.0
		for x in 40:
			var dx := absf(x - 19.5)
			if dx > half or (y > 52 and dx < 1.5):
				continue
			var edge := dx > half - 1.5
			img.set_pixel(x, y, Color(0.62, 0.48, 0.46) if edge else Color(0.3, 0.24, 0.29))
	var frames := SpriteFrames.new()
	frames.add_frame(&"default", ImageTexture.create_from_image(img))
	return frames


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var c := Color(0.6, 0.9, 1.0)
	draw_rect(Rect2(-10, -72 - lift * PPM, 20, 72), Color(c, 0.35))
	StageDraw.label(self, Vector2(-14, -76 - lift * PPM), name, c)
