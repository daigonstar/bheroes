@tool
class_name StageBossArena
extends Node2D
## Where a boss fight happens. Walls close at the left and right edges once
## the hero walks past the dashed trigger line.
##   x of the node   left wall
##   y of the node   the arena floor
##   width           distance to the right wall (drag the side handles)
##   trigger_offset  how far right of the left wall the fight starts
##   music           track that plays during the fight (docs/dev/music.md)
## Only drawn in the editor.

@export var width := 1260.0:
	set(v):
		width = maxf(v, 8.0)
		queue_redraw()
@export var trigger_offset := 160.0:
	set(v):
		trigger_offset = v
		queue_redraw()
## Music for the fight: a file name in assets/music/ without its extension.
## Empty keeps the zone's music. When the boss is beaten (or the hero dies and
## the fight resets) the zone's music comes back.
@export var music: StringName = &"":
	set(v):
		music = v
		queue_redraw()

## Handles in the editor resize this. Only x is used.
var size: Vector2:
	get: return Vector2(width, 16)
	set(v): width = v.x


func _ready() -> void:
	visible = Engine.is_editor_hint()


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var c := Color(1.0, 0.3, 0.3)
	draw_rect(Rect2(0, 0, width, 16), Color(c, 0.2))
	draw_line(Vector2(0, -200), Vector2(0, 16), c, 3.0)
	draw_line(Vector2(width, -200), Vector2(width, 16), c, 3.0)
	for y in range(-200, 16, 10):
		draw_line(Vector2(trigger_offset, y), Vector2(trigger_offset, y + 5), Color(c, 0.7), 1.0)
	StageDraw.label(self, Vector2(6, -186), "boss arena (fight starts at dashed line)" + ("   music: " + music if music != &"" else ""), c)
