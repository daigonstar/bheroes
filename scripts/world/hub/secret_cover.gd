@tool
class_name SecretCover
extends Node2D
## A false wall over a hidden space. It looks like plain rock until the hero
## is inside it, then fades out; it fades back when they leave.

@export var size := Vector2(200, 100):
	set(v):
		size = v
		queue_redraw()
@export var texture: Texture2D
@export var shade := Color(0.42, 0.26, 0.29)


func _ready() -> void:
	z_index = 30
	var flat := CanvasItemMaterial.new()  # lamps behind the wall mustn't light it
	flat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = flat
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func hides(point: Vector2) -> bool:
	return Rect2(global_position, size).has_point(point)


## The hub calls this every frame.
func update(hero_at: Vector2, delta: float) -> void:
	modulate.a = move_toward(modulate.a, 0.0 if hides(hero_at) else 1.0, delta * 4.0)


func _draw() -> void:
	if texture and not Engine.is_editor_hint():
		draw_texture_rect_region(texture, Rect2(Vector2.ZERO, size), Rect2(Vector2.ZERO, size / 2.0), shade)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.7, 0.4, 0.9, 0.25))
		StageDraw.label(self, Vector2(4, 12), "%s (fades when the hero is inside)" % name, Color(0.9, 0.7, 1))
