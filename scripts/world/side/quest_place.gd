@tool
class_name QuestPlace
extends Area2D
## Leaves a mark the first time the hero gets here, for a quest step such as
## "find the old siding". Nothing is drawn in the game.

@export var mark_id: StringName = &""
@export var size := Vector2(80, 120):
	set(v):
		size = v
		queue_redraw()


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	if Engine.is_editor_hint():
		return
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = Vector2(0, -size.y * 0.5)
	add_child(shape)
	body_entered.connect(func(body: Node) -> void:
		if body is HeroController:
			Party.mark(mark_id))


func _draw() -> void:
	if Engine.is_editor_hint():
		var c := Color(0.6, 1.0, 0.7)
		draw_rect(Rect2(-size.x * 0.5, -size.y, size.x, size.y), Color(c, 0.6), false, 1.0)
		StageDraw.label(self, Vector2(-size.x * 0.5, -size.y - 4), "reach: %s" % mark_id, c)
