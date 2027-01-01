@tool
class_name ContainmentPylon
extends Node2D
## One of the posts Archon drove into the edge of the Scar to hold it still. It
## does the opposite: strike it and the slabs it was pulling on (Platforms) stop
## coming and going. Any attack works. Stays broken once its mark is left.

signal struck

const STEEL := Color(0.5, 0.54, 0.6)
## How tall the model is, in game pixels.
const MODEL_HEIGHT := 116.0

@export var mark_id: StringName = &""
@export var platforms: Array[NodePath] = []
@export var height := 92.0:
	set(v):
		height = v
		queue_redraw()

var whole := true
var _t := 0.0
var _model: Ps1Set


func _ready() -> void:
	z_index = 2
	if Engine.is_editor_hint():
		return
	var box := Hurtbox.new()
	box.collision_layer = Combat.LAYER_ENEMY_HURTBOX
	box.collision_mask = 0
	box.monitoring = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(34, height)
	shape.shape = rect
	shape.position = Vector2(0, -height / 2.0)
	box.add_child(shape)
	add_child(box)
	_add_model.call_deferred()
	if mark_id != &"" and Party.has_mark(mark_id):
		_let_go.call_deferred()


func take_hit(hit: HitInfo) -> bool:
	if not whole:
		return false
	_let_go()
	Party.mark(mark_id)
	Sfx.play_at(&"turret_cut", global_position)
	AttackFx.impact(get_parent(), position + Vector2(0, -height * 0.6), StasisPocket.EMERALD, 34.0, hit.facing)
	GameFeel.shake(3.0, 0.3)
	struck.emit()
	return true


func _add_model() -> void:
	_model = Ward3Model.add(self, "pylon")
	if _model:
		_model.scale = Vector3.ONE * height / MODEL_HEIGHT
		Ward3Model.move(_model, global_position)
		_show_light()


## Its ring of light is the only glowing part of the model.
func _show_light() -> void:
	for part: MeshInstance3D in _model.find_children("*neon*", "MeshInstance3D", true, false):
		part.visible = whole


func _let_go() -> void:
	whole = false
	if _model:
		_show_light()
	for path in platforms:
		var slab := get_node_or_null(path) as DebrisPlatform
		if slab:
			slab.settle()
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if whole:
		queue_redraw()


func _draw() -> void:
	var glow := StasisPocket.EMERALD
	if _model == null:
		draw_rect(Rect2(-8, -height, 16, height), STEEL if whole else STEEL.darkened(0.5))
	if whole:
		var beat := 0.5 + 0.5 * sin(_t * 6.0)
		draw_circle(Vector2(0, -height * 0.84), 8.0 + beat * 3.0, Color(glow, 0.22))
	elif int(_t * 8.0) % 5 == 0:
		draw_rect(Rect2(-2, -height * 0.72, 4, 3), Color(0.9, 1.0, 0.95))
	if Engine.is_editor_hint():
		StageDraw.label(self, Vector2(-20, -height - 14), "%s (strike it: slabs stay)" % name, glow)
