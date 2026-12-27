@tool
class_name QuestFight
extends Node2D
## Leaves a mark once every enemy inside its box when the stage starts is
## beaten, for a quest step such as "clear the court". No walls: for a fight
## that locks you in, use an AmbushArena and give that a mark_id instead.
## If a Courier Board contract counts the mark, nobody is here until it has been
## asked for (Party.objective_open).

@export var mark_id: StringName = &""
@export var size := Vector2(400, 200):
	set(v):
		size = v
		queue_redraw()

var _left := 0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var box := Rect2(global_position, size)
	var inside: Array[Enemy] = []
	for enemy in get_tree().get_nodes_in_group(&"enemy"):
		if enemy is Enemy and box.has_point(enemy.global_position):
			_left += 1
			inside.append(enemy)
			enemy.defeated.connect(func(_e: Node) -> void:
				_left -= 1
				if _left == 0:
					Party.mark(mark_id))
	ObjectiveHold.place(self, mark_id, inside)


func _draw() -> void:
	if Engine.is_editor_hint():
		var c := Color(1.0, 0.5, 0.4)
		draw_rect(Rect2(Vector2.ZERO, size), Color(c, 0.6), false, 1.0)
		StageDraw.label(self, Vector2(4, -4), "beat everyone here: %s" % mark_id, c)
