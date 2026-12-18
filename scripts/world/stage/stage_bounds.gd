@tool
class_name StageBounds
extends Node2D
## How far the camera may scroll. Drag the node to move the top-left corner
## and drag the orange handles (or edit size) to resize it. Only drawn in the
## editor.

@export var size := Vector2(6400, 960):
	set(v):
		size = v
		queue_redraw()


func _ready() -> void:
	visible = Engine.is_editor_hint()


func rect() -> Rect2:
	return Rect2(global_position, size)


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var c := Color(0.4, 0.85, 1.0, 0.9)
	draw_rect(Rect2(Vector2.ZERO, size), c, false, 2.0)
	StageDraw.label(self, Vector2(6, 16), "camera bounds", c)
