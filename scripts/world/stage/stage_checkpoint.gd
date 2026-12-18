@tool
class_name StageCheckpoint
extends Node2D
## A respawn point. Put the node where the hero should reappear; once the
## hero has walked past trigger_offset (the dashed line), dying sends them
## back here. Only drawn in the editor.

@export var trigger_offset := -40.0:
	set(v):
		trigger_offset = v
		queue_redraw()


func trigger_x() -> float:
	return global_position.x + trigger_offset


func _ready() -> void:
	visible = Engine.is_editor_hint()


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var c := Color(1.0, 0.9, 0.3)
	draw_line(Vector2.ZERO, Vector2(0, -40), c, 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -40), Vector2(16, -34), Vector2(0, -28)]), c)
	for y in range(-120, 40, 10):
		draw_line(Vector2(trigger_offset, y), Vector2(trigger_offset, y + 5), Color(c, 0.7), 1.0)
	StageDraw.label(self, Vector2(4, -44), "checkpoint", c)
