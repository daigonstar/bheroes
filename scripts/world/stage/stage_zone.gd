@tool
class_name StageZone
extends Node2D
## When the hero walks past this node's x, the zone changes: its name shows
## on screen (leave title empty for none), the rain turns on or off, the
## lighting fades to ambient and the music crossfades to this zone's track.
## Only drawn in the editor; y doesn't matter.

@export var title := "":
	set(v):
		title = v
		queue_redraw()
@export var subtitle := "":
	set(v):
		subtitle = v
		queue_redraw()
@export var rain := true:
	set(v):
		rain = v
		queue_redraw()
@export var ambient := Color.WHITE:
	set(v):
		ambient = v
		queue_redraw()
## Music track for this zone: the name of a file in assets/music/ without
## its extension (e.g. cinder_street). Leave empty to keep the previous
## zone's music playing. See docs/dev/music.md.
@export var music: StringName = &"":
	set(v):
		music = v
		queue_redraw()


func _ready() -> void:
	visible = Engine.is_editor_hint()


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var c := Color(0.5, 1.0, 0.6)
	for y in range(-400, 260, 12):
		draw_line(Vector2(0, y), Vector2(0, y + 6), c, 1.0)
	draw_rect(Rect2(2, -40, 14, 14), ambient)
	var text := title if title != "" else "(zone)"
	if subtitle != "":
		text += " / " + subtitle
	StageDraw.label(self, Vector2(20, -28), text + ("  rain" if rain else ""), c)
	if music != &"":
		StageDraw.label(self, Vector2(20, -16), "music: " + music, c)
