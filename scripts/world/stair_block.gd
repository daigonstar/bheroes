@tool
class_name StairBlock
extends SolidBlock
## A flight of stairs. The box is the whole flight, and it climbs from the bottom
## of the box to the top, to the right (or to the left with Down Right on). The
## hero walks up a smooth slope that touches the front edge of every step; the
## steps themselves are in the 3D set.
##
## Keep it no steeper than about one up for two along (three up for four along
## for a steel indoor stair): a hero slides on more than 45 degrees, and it stops
## looking like a stair long before that.
##
## Walk Past is for a stair in the middle of a room. The floor in front of it
## stays open: a hero takes the stair by holding up at its foot, by landing on it
## or by walking onto it from the top, and down + jump drops through it. It
## follows one hero, so it's for places with a single hero, like the hub.

## How thick the walkable part of a Walk Past stair is.
const SLAB := 12.0
## Half the width of the widest hero's body (Body Size in data/heroes/).
const HERO_HALF := 9.0
## How far to either side of the foot up can be held to take the stair.
const FOOT_IN := 10.0
const FOOT_OUT := 20.0

@export var down_right := false:
	set(v):
		down_right = v
		_rebuild()
@export var walk_past := false:
	set(v):
		walk_past = v
		_rebuild()

## True while the hero is on a Walk Past stair, or about to be.
var in_use := false
var _snap_before := 1.0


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
	slope.points = _slab() if walk_past else _corners()
	shape_node.shape = slope
	shape_node.position = Vector2.ZERO
	if walk_past:
		process_physics_priority = -5  # decided before the hero moves
		collision_layer = (1 << 5) if in_use else 0
	set_physics_process(walk_past and not Engine.is_editor_hint())


## Only the steps themselves. A hero's body is a box, so its uphill corner is what
## rests on the slope: the slab sits lower by that much, which puts the middle of
## the feet on the steps. It carries on a little way under the floor above, so
## nobody falls through the gap at the top.
func _slab() -> PackedVector2Array:
	var low := HERO_HALF * size.y / size.x
	var pts := PackedVector2Array([Vector2(-HERO_HALF - 12.0, 0), Vector2(-HERO_HALF, 0), Vector2(size.x, size.y + low),
		Vector2(size.x, size.y + low + SLAB), Vector2(-HERO_HALF - 12.0, SLAB)])
	if not down_right:
		for i in pts.size():
			pts[i].x = size.x - pts[i].x
	return pts


func _physics_process(_delta: float) -> void:
	var hero := get_tree().get_first_node_in_group(&"hero") as HeroController
	if hero == null:
		return
	var take := _takes(hero)
	if take == in_use:
		return
	in_use = take
	collision_layer = (1 << 5) if in_use else 0
	if in_use:
		_snap_before = hero.floor_snap_length
		hero.floor_snap_length = 9.0  # feet stay on the steps on the way down
	else:
		hero.floor_snap_length = _snap_before


func _takes(hero: HeroController) -> bool:
	var at := hero.global_position
	var out := 1.0 if down_right else -1.0  # from the top towards the foot
	var foot := Vector2(global_position.x + (size.x if down_right else 0.0), global_position.y + size.y)
	var past_foot := (at.x - foot.x) * out  # above 0: on the floor beyond it
	if past_foot > FOOT_OUT or past_foot < -size.x - 12.0 or hero.is_dropping():
		return false
	if in_use:
		return true
	if at.y <= surface_y(at.x) + 2.0 and at.y < foot.y - 2.0:
		return true  # from above
	if past_foot < -FOOT_IN or not hero.is_on_floor() or absf(at.y - foot.y) > 2.0 \
			or not hero.input.is_held(&"move_up") or hero.input.move_axis() * out > 0.2:
		return false
	hero.global_position.y = minf(at.y, surface_y(at.x))  # onto the first step
	return true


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
