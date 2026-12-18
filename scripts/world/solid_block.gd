@tool
class_name SolidBlock
extends StaticBody2D
## A rectangle of level geometry: something the hero stands on or bumps
## into. Move it with the mouse, resize it with the orange handles (needs the
## Stage Tools plugin) or type a size in the inspector. one_way blocks can be
## jumped through from below and dropped through with down + jump.
## kind tells the Blender set builder what to build there (street, wall,
## awning, balcony, catwalk, crate, ...); it doesn't change gameplay.

@export var size := Vector2(64, 16):
	set(v):
		size = v
		_rebuild()
@export var one_way := false:
	set(v):
		one_way = v
		_rebuild()
@export var kind := "wall":
	set(v):
		kind = v
		queue_redraw()
## Something a script brings to life (e.g. the boss van): the Blender build
## leaves it out of the static set.
@export var live := false
@export var fill := Color(0.13, 0.11, 0.2):
	set(v):
		fill = v
		queue_redraw()
@export var edge := Color(0.98, 0.52, 0.2):
	set(v):
		edge = v
		queue_redraw()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	queue_redraw()
	var shape_node := get_node_or_null(^"Shape") as CollisionShape2D
	if shape_node == null:
		shape_node = CollisionShape2D.new()
		shape_node.name = "Shape"
		add_child(shape_node)
	var rect := RectangleShape2D.new()
	rect.size = size
	shape_node.shape = rect
	shape_node.position = size / 2.0
	shape_node.one_way_collision = one_way
	# The block draws itself, so the editor needn't paint the shape blue too.
	shape_node.debug_color = Color.TRANSPARENT
	collision_layer = (1 << 5) if one_way else 1
	collision_mask = 0
	queue_redraw()


## Editor handles call this; size never goes below 2 x 2.
func set_rect(pos: Vector2, new_size: Vector2) -> void:
	global_position = pos
	size = new_size.max(Vector2(2, 2))


func _draw() -> void:
	if one_way:
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, 4)), fill.lightened(0.15))
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, 1)), edge)
		for x in range(4, int(size.x), 12):
			draw_rect(Rect2(x, 4, 2, 4), fill)
		if Engine.is_editor_hint():
			StageDraw.label(self, Vector2(2, -3), "%s (%s, one way)" % [name, kind], Color(1, 1, 1, 0.8))
		return
	_draw_body()
	if Engine.is_editor_hint():
		StageDraw.label(self, Vector2(4, 14), "%s (%s)" % [name, kind], Color(1, 1, 1, 0.8))


func _draw_body() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), fill)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, 2)), edge)
	draw_rect(Rect2(0, 2, size.x, 2), fill.lightened(0.2))
	# A simple brick pattern so motion reads against it.
	var c := fill.darkened(0.25)
	for y in range(8, int(size.y), 10):
		draw_line(Vector2(0, y), Vector2(size.x, y), c)
		var shift := 0 if (y / 10) % 2 == 0 else 12
		for x in range(shift, int(size.x), 24):
			draw_line(Vector2(x, y), Vector2(x, mini(y + 10, int(size.y))), c)
