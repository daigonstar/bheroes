@tool
class_name SideArea
extends Node2D
## A place off the main route: an alley, a courtyard, a hall. Draw its box
## around the place (drag the orange handles). When a door leads the hero into
## the box, the stage keeps the camera inside it, shows its name, sets its
## light, rain and music, and puts a fallen hero back at the door they used.

@export var title := ""
@export var subtitle := ""
## At least 640 x 360, one screen: the camera stays inside.
@export var size := Vector2(1200, 360):
	set(v):
		size = v
		queue_redraw()
@export var ambient := Color(0.48, 0.46, 0.57)
@export var rain := true
## The name of a track in assets/music/. Empty keeps the music that's playing.
@export var music: StringName = &""
## Off for a place nobody walks into, such as a memory: it isn't on the ward map.
@export var on_map := true


## The district scene this area is part of, if it's in one.
func district() -> SideDistrict:
	var node := get_parent()
	while node and not node is SideDistrict:
		node = node.get_parent()
	return node as SideDistrict


func rect() -> Rect2:
	return Rect2(global_position, size)


func _ready() -> void:
	add_to_group(&"side_area")
	visible = Engine.is_editor_hint()


func _draw() -> void:
	if Engine.is_editor_hint():
		var c := Color(0.55, 1.0, 0.75, 0.9)
		draw_rect(Rect2(Vector2.ZERO, size), c, false, 2.0)
		StageDraw.label(self, Vector2(6, 16), "%s (side area)" % (title if title else String(name)), c)
