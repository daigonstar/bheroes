@tool
class_name MovingPlatform
extends AnimatableBody2D
## A platform that glides between where you place it and place + travel, with a
## short stop at each end. The hero rides it, can jump up through it and can
## drop through it with down + jump. In the game the 3D model for its style is
## drawn at the same spot, so it lines up with the set.

## Model for each style, 3 m (120 px) wide; it is stretched to the platform's width.
const MODELS := {
	"hoist": "res://assets/3d/ward7/kit/hoist.glb",
	"meat_rail": "res://assets/3d/ward7/kit/meat_rail.glb",
	"gondola": "res://assets/3d/centre/kit/gondola.glb",
	"lift": "res://assets/3d/centre/kit/lift.glb",
	"debris": "res://assets/3d/ward3/kit/debris.glb",
}
const MODEL_WIDTH := 120.0
const PX_PER_M := 40.0
const HEIGHT := 12.0

## Width and thickness in game pixels.
@export var size := Vector2(120, HEIGHT):
	set(v):
		size = Vector2(maxf(v.x, 40.0), HEIGHT)
		_rebuild()
## How far it goes from its starting place. (300, 0) is right, (0, -150) is up.
@export var travel := Vector2(200, 0):
	set(v):
		travel = v
		queue_redraw()
## Seconds for one way.
@export_range(0.5, 12.0, 0.1) var travel_time := 2.6
## Seconds it waits at each end.
@export_range(0.0, 5.0, 0.1) var wait_time := 0.8
## Start this many seconds into the cycle, so neighbours don't move in step.
@export var phase_offset := 0.0
@export_enum("hoist", "meat_rail", "gondola", "lift", "debris") var style := "hoist"
## Textures for the model.
@export_dir var texture_dir := "res://assets/textures/ward7"

var _home := Vector2.ZERO
var _clock := 0.0
var _model: Node3D


func _ready() -> void:
	_home = position
	_clock = phase_offset
	_rebuild()
	if Engine.is_editor_hint():
		return
	sync_to_physics = true
	position = _home + travel * progress()
	_add_model.call_deferred()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_clock += delta
	position = _home + travel * progress()


func _process(_delta: float) -> void:
	if _model:
		_model.position = Vector3((global_position.x + size.x / 2.0) / PX_PER_M, -global_position.y / PX_PER_M, 0)


## 0 at the starting place, 1 at the far end, easing in and out.
func progress() -> float:
	var t := fposmod(_clock, 2.0 * (travel_time + wait_time))
	if t < wait_time:
		return 0.0
	t -= wait_time
	if t < travel_time:
		return smoothstep(0.0, 1.0, t / travel_time)
	t -= travel_time
	if t < wait_time:
		return 1.0
	return smoothstep(1.0, 0.0, (t - wait_time) / travel_time)


## Tests set the clock to put the platform at one end.
func set_cycle_time(seconds: float) -> void:
	_clock = seconds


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
	var path: String = MODELS.get(style, "")
	if set_3d == null or not ResourceLoader.exists(path):
		return
	var dressed := Ps1Set.new()
	dressed.own_textures = texture_dir
	dressed.more_textures = PackedStringArray(["res://assets/textures/centre"])
	dressed.add_child((load(path) as PackedScene).instantiate())
	dressed.scale.x = size.x / MODEL_WIDTH
	set_3d.add_child(dressed)
	_model = dressed
	queue_redraw()


func _draw() -> void:
	if _model:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.3, 0.28, 0.36))
	draw_rect(Rect2(0, 0, size.x, 2), Color(1.0, 0.72, 0.3))
	if Engine.is_editor_hint():
		var c := Color(1.0, 0.72, 0.3, 0.8)
		draw_dashed_line(size / 2.0, size / 2.0 + travel, c, 1.0, 6.0)
		draw_rect(Rect2(travel, size), c, false, 1.0)
		StageDraw.label(self, Vector2(2, -4), "%s (moves to the dashed box)" % name, c)
