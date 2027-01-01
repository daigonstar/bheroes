class_name SpriteSheet
extends RefCounted
## Loads a character sheet described by an anims.json file and turns it into
## SpriteFrames for an AnimatedSprite2D.
##
## Simple layout: one animation per row, every cell cell_w x cell_h, the
## character's feet at (anchor_x, anchor_y) inside each cell. New sheets only
## need to follow this layout and come with their own anims.json.
##
## Two optional extras, both written by tools/pack_hero_sheets.py:
##   density  how many picture pixels make one game pixel. Everything else in
##            anims.json stays in game pixels, so a finer sheet never changes a
##            hitbox, an offset or a size on screen.
##   scale    how big to draw it, 1 if left out (a stand-in borrowed from somebody taller).
##   boxes    per animation, one [x, y, w, h, left, top] per frame: where the
##            trimmed frame is in the sheet, and where it sits in its cell.

static var _cache := {}

var frames: SpriteFrames
var anchor := Vector2.ZERO
var cell_size := Vector2i.ZERO
## Picture pixels per game pixel, each way. 1 for the old chunky sheets.
var density := 1
## How big the person is drawn, beside a full-size one. For a stand-in borrowed
## from somebody taller.
var scale := 1.0


static func load_sheet(json_path: String) -> SpriteSheet:
	if _cache.has(json_path):
		return _cache[json_path]
	var text := FileAccess.get_file_as_string(json_path)
	var meta: Variant = JSON.parse_string(text)
	if typeof(meta) != TYPE_DICTIONARY:
		push_error("SpriteSheet: can't read %s" % json_path)
		return null
	var sheet := SpriteSheet.new()
	var texture: Texture2D = load(json_path.get_base_dir().path_join(meta["sheet"]))
	sheet.density = int(meta.get("density", 1))
	sheet.scale = float(meta.get("scale", 1.0))
	if sheet.density > 1:
		# The picture is finer than the game's pixels. Telling Godot it is smaller
		# than it is keeps every size, offset and shader in game pixels.
		var fine := ImageTexture.create_from_image(texture.get_image())
		fine.set_size_override(Vector2i(texture.get_size()) / sheet.density)
		texture = fine
	sheet.cell_size = Vector2i(int(meta["cell_w"]), int(meta["cell_h"]))
	sheet.anchor = Vector2(meta["anchor_x"], meta["anchor_y"])
	sheet.frames = SpriteFrames.new()
	sheet.frames.remove_animation(&"default")
	var anims: Dictionary = meta["animations"]
	for anim_name: String in anims:
		var a: Dictionary = anims[anim_name]
		sheet.frames.add_animation(anim_name)
		sheet.frames.set_animation_speed(anim_name, float(a["fps"]))
		sheet.frames.set_animation_loop(anim_name, bool(a["loop"]))
		if a.has("speed"):
			sheet.frames.set_meta(StringName(anim_name + "_speed"), float(a["speed"]))
		for i in int(a["frames"]):
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			if a.has("boxes"):
				# Trimmed frame: where it is in the sheet, then where it sits in its cell.
				var b: Array = a["boxes"][i]
				var size := Vector2(b[2], b[3])
				atlas.region = Rect2(Vector2(b[0], b[1]), size)
				atlas.margin = Rect2(Vector2(b[4], b[5]), Vector2(sheet.cell_size) - size)
			else:
				atlas.region = Rect2(Vector2(i, int(a["row"])) * Vector2(sheet.cell_size), sheet.cell_size)
			sheet.frames.add_frame(anim_name, atlas)
	_cache[json_path] = sheet
	return sheet


## Make an animation out of frames the sheet already has. Each pick is
## "animation:frame", counting from 0. Does nothing if the sheet has its own.
func borrow(anim: StringName, picks: PackedStringArray, fps := 20.0) -> void:
	if frames.has_animation(anim) or picks.is_empty():
		return
	var textures: Array[Texture2D] = []
	for pick in picks:
		var from := pick.get_slice(":", 0)
		var index := pick.get_slice(":", 1).to_int()
		if not frames.has_animation(from) or index >= frames.get_frame_count(from):
			push_error("SpriteSheet: no frame %s to borrow for %s" % [pick, anim])
			return
		textures.append(frames.get_frame_texture(from, index))
	frames.add_animation(anim)
	frames.set_animation_speed(anim, fps)
	frames.set_animation_loop(anim, false)
	for texture in textures:
		frames.add_frame(anim, texture)


## Take animations this sheet lacks from another sheet of the same person, so
## they still have them when they wear these clothes. Leave `line_up` off if you
## place the feet yourself, with the other sheet's anchor and cell size: a
## Sprite3D can't mirror a frame that was moved over in its cell.
func fill_from(other: SpriteSheet, names: Array[StringName], line_up := true) -> void:
	for anim in names:
		if frames.has_animation(anim) or not other.frames.has_animation(anim):
			continue
		frames.add_animation(anim)
		frames.set_animation_speed(anim, other.frames.get_animation_speed(anim))
		frames.set_animation_loop(anim, other.frames.get_animation_loop(anim))
		for i in other.frames.get_frame_count(anim):
			var atlas := other.frames.get_frame_texture(anim, i).duplicate() as AtlasTexture
			if line_up:
				atlas.margin.position += anchor - other.anchor  # the feet stay where they were
			frames.add_frame(anim, atlas)


## Point an AnimatedSprite2D at this sheet, with its feet on the node origin.
func apply_to(sprite: AnimatedSprite2D) -> void:
	sprite.sprite_frames = frames
	sprite.centered = false
	sprite.offset = -anchor
	sprite.texture_filter = filter_2d()


## The frames of a built run (tools/build_run_cycles.py) where a foot pushes off.
const RUN_PUSHES: Array[int] = [5, 11]

## True on the frame of a run where a foot leaves the ground.
static func pushing_off(sprite: AnimatedSprite2D) -> bool:
	return sprite.animation == &"run" and sprite.frame in RUN_PUSHES and sprite.sprite_frames.has_meta(&"run_speed")


## Step as fast as the character is really moving, in pixels a second, so the
## feet don't slide. Only runs whose sheet says how fast they were drawn for;
## anything else plays at `otherwise`. Takes an AnimatedSprite2D or 3D.
static func keep_step(sprite: Node, speed: float, otherwise := 1.0) -> void:
	var key := StringName(String(sprite.animation) + "_speed")
	if sprite.sprite_frames and sprite.sprite_frames.has_meta(key):
		sprite.speed_scale = clampf(absf(speed) / float(sprite.sprite_frames.get_meta(key)), 0.5, 2.0)
	else:
		sprite.speed_scale = otherwise


## Fine sheets are smoothed, because a window that isn't exactly `density` times
## the game's size would otherwise drop rows of pixels. Chunky ones stay square.
func filter_2d() -> CanvasItem.TextureFilter:
	return CanvasItem.TEXTURE_FILTER_LINEAR if density > 1 else CanvasItem.TEXTURE_FILTER_NEAREST


func filter_3d() -> BaseMaterial3D.TextureFilter:
	return BaseMaterial3D.TEXTURE_FILTER_LINEAR if density > 1 else BaseMaterial3D.TEXTURE_FILTER_NEAREST


## Where the drawing sits inside its cell, in game pixels.
func used_rect(anim: StringName, frame: int) -> Rect2:
	var tex := frames.get_frame_texture(anim, frame) as AtlasTexture
	var region := Rect2i(tex.region.position * density, tex.region.size * density)
	var used := Rect2(tex.atlas.get_image().get_region(region).get_used_rect())
	return Rect2(used.position / density + tex.margin.position, used.size / density)
