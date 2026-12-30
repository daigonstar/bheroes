@tool
class_name DebrisPlatform
extends AnimatableBody2D
## A slab of the avenue hanging over the Scar. It's there for a while, then it's
## somewhere else in time and can't be stood on: only its outline is left. It
## shakes before it goes. Strike the containment pylon that holds it
## (ContainmentPylon) and it stays for good.
##
## The hero can jump up through it, like any thin platform. The 3D slab from the
## set's kit shows while it's solid.

const MODEL := "res://assets/3d/ward3/kit/debris.glb"
const MODEL_WIDTH := 120.0
const PX_PER_M := 40.0
const HEIGHT := 14.0
const SHAKES_FOR := 0.7

@export var size := Vector2(110, HEIGHT):
	set(v):
		size = Vector2(maxf(v.x, 48.0), HEIGHT)
		_rebuild()
@export var solid_time := 2.6
## With 0 it is always there.
@export var ghost_time := 1.4
@export var phase_offset := 0.0
@export_dir var texture_dir := "res://assets/textures/ward3"

var solid := true
var settled := false
var _clock := 0.0
var _model: Node3D


func _ready() -> void:
	_clock = phase_offset
	_rebuild()
	if Engine.is_editor_hint():
		return
	add_to_group(&"debris_platform")
	_set_solid(_should_be_solid())
	_add_model.call_deferred()


func _should_be_solid() -> bool:
	return settled or ghost_time <= 0.0 or fposmod(_clock, solid_time + ghost_time) < solid_time


## Tests set the beat.
func set_cycle_time(seconds: float) -> void:
	_clock = seconds
	_set_solid(_should_be_solid())


## Its pylon has let go: it's here to stay.
func settle() -> void:
	settled = true
	_set_solid(true)
	queue_redraw()


func about_to_go() -> bool:
	return solid and not settled and ghost_time > 0.0 and solid_time - fposmod(_clock, solid_time + ghost_time) < SHAKES_FOR


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_clock += delta
	_set_solid(_should_be_solid())
	queue_redraw()


func _process(_delta: float) -> void:
	if _model:
		_model.visible = solid
		var wobble := sin(_clock * 55.0) * 0.03 if about_to_go() else 0.0
		_model.position = Vector3((global_position.x + size.x / 2.0) / PX_PER_M + wobble, -global_position.y / PX_PER_M, 0)


func _set_solid(v: bool) -> void:
	solid = v
	collision_layer = (1 << 5) if v else 0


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
	collision_layer = 1 << 5
	collision_mask = 0
	queue_redraw()


func _add_model() -> void:
	var set_3d := get_tree().get_first_node_in_group(&"set_3d")
	if set_3d == null or not ResourceLoader.exists(MODEL):
		return
	var dressed := Ps1Set.new()
	dressed.own_textures = texture_dir
	dressed.more_textures = PackedStringArray(["res://assets/textures/centre"])
	dressed.add_child((load(MODEL) as PackedScene).instantiate())
	dressed.scale.x = size.x / MODEL_WIDTH
	set_3d.add_child(dressed)
	_model = dressed
	queue_redraw()


func _draw() -> void:
	var glow := StasisPocket.EMERALD
	if Engine.is_editor_hint():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.36, 0.34, 0.38))
		draw_rect(Rect2(Vector2.ZERO, size), glow, false, 1.0)
		StageDraw.label(self, Vector2(2, -4), "%s (comes and goes)" % name, glow)
		return
	if not solid:
		var left := solid_time + ghost_time - fposmod(_clock, solid_time + ghost_time)
		var a := 0.75 if left < 0.4 else 0.35
		for x in range(0, int(size.x), 12):
			draw_line(Vector2(x, 0), Vector2(minf(x + 7.0, size.x), 0), Color(glow, a), 1.5)
			draw_line(Vector2(x, HEIGHT), Vector2(minf(x + 7.0, size.x), HEIGHT), Color(glow, a * 0.6), 1.0)
		return
	if _model == null:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.36, 0.34, 0.38))
	draw_line(Vector2.ZERO, Vector2(size.x, 0), Color(glow, 0.95 if not about_to_go() or int(_clock * 14.0) % 2 == 0 else 0.2), 2.0)
