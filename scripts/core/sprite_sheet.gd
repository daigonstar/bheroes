class_name SpriteSheet
extends RefCounted
## Loads a character sheet described by an anims.json file and turns it into
## SpriteFrames for an AnimatedSprite2D.
##
## Sheet layout: one animation per row, every cell cell_w x cell_h, the
## character's feet at (anchor_x, anchor_y) inside each cell. New sheets only
## need to follow this layout and come with their own anims.json.

static var _cache := {}

var frames: SpriteFrames
var anchor := Vector2.ZERO
var cell_size := Vector2i.ZERO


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
		for i in int(a["frames"]):
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(i * sheet.cell_size.x, int(a["row"]) * sheet.cell_size.y, sheet.cell_size.x, sheet.cell_size.y)
			sheet.frames.add_frame(anim_name, atlas)
	_cache[json_path] = sheet
	return sheet


## Point an AnimatedSprite2D at this sheet, with its feet on the node origin.
func apply_to(sprite: AnimatedSprite2D) -> void:
	sprite.sprite_frames = frames
	sprite.centered = false
	sprite.offset = -anchor
