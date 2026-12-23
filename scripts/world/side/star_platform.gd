@tool
class_name StarPlatform
extends StaticBody2D
## A ledge made of stars. Until the crew has Astral Sight it is only a glint in
## the air, and nobody can stand on it. After that it is solid, can be jumped up
## through and dropped through, like any thin platform. Place it by its top
## left corner. It costs no 3D: the game draws it.

@export var size := Vector2(110, 10):
	set(v):
		size = Vector2(maxf(v.x, 40.0), 10.0)
		_rebuild()

var _t := 0.0


func _ready() -> void:
	z_index = 2
	_t = position.x * 0.01  # so a row of them doesn't twinkle in step
	_rebuild()
	if not Engine.is_editor_hint():
		Party.marked.connect(func(id: StringName) -> void:
			if id == AstralSight.MARK:
				_rebuild())


func shown() -> bool:
	return Engine.is_editor_hint() or AstralSight.awake()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	var shape_node := get_node_or_null(^"Shape") as CollisionShape2D
	if shape_node == null:
		shape_node = CollisionShape2D.new()
		shape_node.name = "Shape"
		add_child(shape_node)
	var rect := RectangleShape2D.new()
	rect.size = size
	shape_node.shape = rect
	shape_node.position = size / 2.0
	shape_node.one_way_collision = true
	shape_node.debug_color = Color.TRANSPARENT
	collision_layer = (1 << 5) if shown() else 0
	collision_mask = 0
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var twinkle := 0.5 + 0.5 * sin(_t * 2.2)
	if not shown():
		if twinkle > 0.8:  # now and then, something catches the light
			AstralSight.draw_star(self, size / 2.0, 3.0, (twinkle - 0.8) * 2.5)
		return
	draw_rect(Rect2(0, 0, size.x, 6), Color(AstralSight.STAR, 0.16 + 0.08 * twinkle))
	draw_rect(Rect2(0, 0, size.x, 2), Color(AstralSight.STAR, 0.85))
	# Stars along it, joined up like a constellation.
	var n := maxi(3, int(size.x / 30.0) + 1)
	var last := Vector2.ZERO
	for i in n:
		var at := Vector2(4.0 + (size.x - 8.0) * i / (n - 1), 2.0 + (4.0 if i % 2 else 0.0))
		if i > 0:
			draw_line(last, at, Color(AstralSight.GOLD, 0.5), 1.0)
		AstralSight.draw_star(self, at, 4.0 + 1.5 * sin(_t * 3.0 + i * 1.9))
		last = at
	if Engine.is_editor_hint():
		StageDraw.label(self, Vector2(2, -4), "%s (needs Astral Sight)" % name, AstralSight.STAR)
