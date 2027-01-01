@tool
class_name StairBlock
extends SolidBlock
## A flight of stairs. The box is the whole flight, and it climbs from the bottom
## of the box to the top, to the right (or to the left with Down Right on). The
## hero walks up a smooth slope that touches the front edge of every step; the
## steps themselves are in the 3D set.
##
## Keep it no steeper than about one up for two along: a hero slides on more
## than 45 degrees, and it stops looking like a stair long before that.

@export var down_right := false:
	set(v):
		down_right = v
		_rebuild()


## The height of the stair (global y) at a global x.
func surface_y(x: float) -> float:
	var t := clampf((x - global_position.x) / size.x, 0.0, 1.0)
	return global_position.y + size.y * (t if down_right else 1.0 - t)


func _corners() -> PackedVector2Array:
	var top := Vector2.ZERO if down_right else Vector2(size.x, 0)
	return PackedVector2Array([top, Vector2(size.x, size.y), Vector2(0, size.y)])


func _rebuild() -> void:
	super()
	var shape_node := get_node_or_null(^"Shape") as CollisionShape2D
	if shape_node == null:
		return
	var slope := ConvexPolygonShape2D.new()
	slope.points = _corners()
	shape_node.shape = slope
	shape_node.position = Vector2.ZERO


func _draw_body() -> void:
	draw_colored_polygon(_corners(), fill)
	var c := _corners()
	draw_line(c[0], c[2] if not down_right else c[1], edge, 2.0)


## The flight as a row of upright boxes, for maps that only know boxes.
func slices(width := 40.0) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var x := 0.0
	while x < size.x:
		var w := minf(width, size.x - x)
		var y := surface_y(global_position.x + x + w * 0.5)
		out.append(Rect2(global_position.x + x, y, w, global_position.y + size.y - y))
		x += w
	return out
