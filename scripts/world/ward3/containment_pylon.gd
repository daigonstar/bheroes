@tool
class_name ContainmentPylon
extends Node2D
## One of the posts Archon drove into the edge of the Scar to hold it still. It
## does the opposite: strike it and the slabs it was pulling on (Platforms) stop
## coming and going. Any attack works. Stays broken once its mark is left.

signal struck

const STEEL := Color(0.5, 0.54, 0.6)

@export var mark_id: StringName = &""
@export var platforms: Array[NodePath] = []
@export var height := 92.0:
	set(v):
		height = v
		queue_redraw()

var whole := true
var _t := 0.0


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


func _let_go() -> void:
	whole = false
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
	var dark := Color(0.1, 0.1, 0.14)
	var glow := StasisPocket.EMERALD
	draw_rect(Rect2(-14, -8, 28, 8), dark)
	draw_rect(Rect2(-12, -7, 24, 6), STEEL.darkened(0.3))
	var top := -height if whole else -height * 0.55
	draw_rect(Rect2(-6, top, 12, -top - 7), dark)
	draw_rect(Rect2(-4, top + 2, 8, -top - 10), STEEL)
	draw_rect(Rect2(-4, top + 2, 2, -top - 10), STEEL.lightened(0.35))
	for y in range(int(top) + 14, -14, 16):
		draw_rect(Rect2(-7, y, 14, 4), dark)
		draw_rect(Rect2(-5, y + 1, 10, 2), glow if whole else Color(0.2, 0.26, 0.26))
	if whole:
		var beat := 0.5 + 0.5 * sin(_t * 7.0)
		draw_circle(Vector2(0, top - 4), 5.0 + beat * 2.0, Color(glow, 0.4))
		draw_circle(Vector2(0, top - 4), 3.0, Color(0.85, 1.0, 0.94))
	elif int(_t * 8.0) % 5 == 0:
		draw_rect(Rect2(-2, top - 3, 4, 3), Color(0.9, 1.0, 0.95))
	if Engine.is_editor_hint():
		StageDraw.label(self, Vector2(-20, -height - 14), "%s (strike it: slabs stay)" % name, glow)
