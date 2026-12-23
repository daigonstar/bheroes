@tool
class_name HubProp
extends Node2D
## A small 2D thing standing in the hub's 3D rooms: a cushion, a lucky cat, a
## pair of boots. Put it under Props, pick a Texture (assets/decor/hub/) and
## drag it where its bottom edge should be. It's drawn at Depth metres behind
## the hero, so furniture in front covers it, and always at the same pixel
## size as the hero.
##
## A Depth below 0 puts it between the hero and the player instead: nearly
## black, and sliding past a little faster than the room.

@export var texture: Texture2D:
	set(v):
		texture = v
		queue_redraw()
## Metres behind the play plane. Below 0: in front of the hero.
@export_range(-4.0, 4.0, 0.05) var depth := 1.0
## Only here from this point in the story on: a mission's id, a mark or a quest.
@export var appears_after: StringName = &""
## Gone once this has happened.
@export var gone_after: StringName = &""
@export var flip := false:
	set(v):
		flip = v
		queue_redraw()
## In front of the hero only: how many times it repeats sideways, for pipes and
## beams that shouldn't end in mid-air.
@export_range(1, 12) var repeat := 1:
	set(v):
		repeat = v
		queue_redraw()
## Colour of the room's light on it.
@export var tint := Color(0.8, 0.74, 0.72):
	set(v):
		tint = v
		queue_redraw()

const PPM := 40.0
const CAMERA_DISTANCE := 12.0
const FOREGROUND := Color(0.34, 0.29, 0.34)

var sprite: Sprite3D
var _home := Vector2.ZERO


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_process(depth < 0.0 and not Engine.is_editor_hint())
	_home = position
	if depth < 0.0 and not Engine.is_editor_hint():
		z_index = 60
		var flat := CanvasItemMaterial.new()
		flat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = flat


func here() -> bool:
	return Party.happened(appears_after) and (gone_after == &"" or not Party.happened(gone_after))


## Called by the hub with its Set3D node.
func build(set_3d: Node3D) -> void:
	visible = here()
	if depth < 0.0 or texture == null or not visible:
		return
	sprite = Sprite3D.new()
	sprite.name = String(name)
	sprite.texture = texture
	sprite.centered = false
	sprite.shaded = false
	sprite.flip_h = flip
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.pixel_size = (CAMERA_DISTANCE + depth) / CAMERA_DISTANCE / PPM
	sprite.modulate = tint
	sprite.offset = Vector2(-floorf(texture.get_width() / 2.0), 0)
	set_3d.add_child(sprite)
	sprite.global_position = Vector3(global_position.x / PPM, -global_position.y / PPM, -depth)


## Things in front slide past faster, as they're nearer.
func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera:
		var nearer := CAMERA_DISTANCE / (CAMERA_DISTANCE + depth) - 1.0
		position = (_home + (_home - camera.get_screen_center_position()) * Vector2(nearer, 0)).round()


func _draw() -> void:
	if texture == null or (depth >= 0.0 and not Engine.is_editor_hint()):
		return
	var at := Vector2(-floorf(texture.get_width() / 2.0), -texture.get_height())
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1 if flip else 1, 1))
	var count := repeat if depth < 0.0 else 1
	at.x -= texture.get_width() * (count - 1) / 2.0
	for i in count:
		draw_texture(texture, at + Vector2(texture.get_width() * i, 0), tint if depth >= 0.0 else FOREGROUND)
