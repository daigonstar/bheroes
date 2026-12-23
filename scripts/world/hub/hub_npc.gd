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
## Metres behind the play plane. 0 is level with the hero.
@export var depth := 0.6
## Lifts the feet off the floor (metres), for someone sitting on a stool.
@export var lift := 0.0
@export var flip := false
## Colour of the room's light on them.
@export var tint := Color(0.85, 0.78, 0.74)
## Set to a hero's id and they only show while someone else is leading.
@export var hero_id: StringName = &""
## They only show once this mark has been left. Empty: always there.
@export var appears_after: StringName = &""
## An anims.json to borrow until this character has a sheet.
@export_file("*.json") var stand_in := ""
## Which of its animations to borrow; it holds the last frame.
@export var stand_in_anim: StringName = &"victory"

const PPM := 40.0
const CAMERA_DISTANCE := 12.0

var sprite: AnimatedSprite3D


func _ready() -> void:
	queue_redraw()
	if Engine.is_editor_hint():
		return
	if hero_id != &"":
		Party.lead_changed.connect(func(_h: HeroData) -> void: _refresh())
	set_process(appears_after != &"")


func _process(_delta: float) -> void:
	if not Engine.is_editor_hint() and sprite:
		sprite.visible = Party.has_mark(appears_after)
		set_process(not sprite.visible)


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
	var borrowed := false
	var path := "res://assets/npcs/%s/anims.json" % sheet_id
	if not FileAccess.file_exists(path):
		path = stand_in
		borrowed = true
	if path != "" and FileAccess.file_exists(path):
		var sheet := SpriteSheet.load_sheet(path)
		sprite.sprite_frames = sheet.frames
		anchor = sheet.anchor
		cell = Vector2(sheet.cell_size)
	else:
		sprite.sprite_frames = _silhouette()
		cell = Vector2(40, 76)
		anchor = Vector2(20, 76)
	if flip:
		sprite.flip_h = true
		anchor.x = cell.x - anchor.x
	sprite.offset = Vector2(-anchor.x, anchor.y - cell.y)
	sprite.process_mode = Node.PROCESS_MODE_ALWAYS  # keeps moving while a talk box pauses the game
	set_3d.add_child(sprite)
	sprite.global_position = Vector3(global_position.x / PPM, -global_position.y / PPM + lift, -depth)
	if borrowed and sprite.sprite_frames.has_animation(stand_in_anim):
		sprite.animation = stand_in_anim
		sprite.frame = sprite.sprite_frames.get_frame_count(stand_in_anim) - 1
	else:
		var names := sprite.sprite_frames.get_animation_names()
		sprite.play(anim if names.has(anim) else names[0])
	_refresh()


## Plays the "talk" row while they're speaking, if their sheet has one.
func talk(on: bool) -> void:
	if sprite and sprite.is_playing() and sprite.sprite_frames.has_animation(&"talk"):
		sprite.play(&"talk" if on else anim)


func _refresh() -> void:
	if sprite and hero_id != &"":
		sprite.visible = Party.unlocked.has(hero_id) and (Party.lead == null or Party.lead.id != hero_id)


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
