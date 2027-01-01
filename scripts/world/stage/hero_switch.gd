@tool
class_name HeroSwitch
extends Node2D
## A strike plate high on a wall, out of a sword's reach. The right hero's
## ranged move sets it off, and the HeroDoor with the same Gate Id opens. Place
## it by its middle, where a hero can stand level with it and see it.

signal struck

@export var gate_id: StringName = &""

const SIZE := Vector2(26, 30)

var _t := 0.0
var _flash := 0.0


var _model: StageModel


func _ready() -> void:
	z_index = 2
	StageModel.on(self, func(m: StageModel) -> void:
		_model = m
		var r := Rect2(-SIZE / 2.0, SIZE)
		m.block(r, 0.0, 0.5, "metal", Color(0.42, 0.4, 0.52))
		m.block(Rect2(-4, -4, 8, 8), 0.5, 3.0, "metal", Color(0.2, 0.19, 0.25))  # the arm that holds it to the wall
		m.block(Rect2(-9, -9, 18, 18), 2.3, 2.5, "metal", Color(0.3, 0.28, 0.36))
		m.block(r.grow(-4), -0.06, 0.1, "metal", Color(0.6, 0.56, 0.7))
		for p: Vector2 in [Vector2(-11, -13), Vector2(8, -13), Vector2(-11, 10), Vector2(8, 10)]:
			m.block(Rect2(p, Vector2(3, 3)), -0.05, 0.02, "metal", Color(0.75, 0.72, 0.85)))
	# Lit from behind, so the night doesn't dim it: it has to be seen from the street.
	var bright := CanvasItemMaterial.new()
	bright.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = bright
	if Engine.is_editor_hint():
		return
	var box := Hurtbox.new()
	box.collision_layer = Combat.LAYER_ENEMY_HURTBOX
	box.collision_mask = 0
	box.monitoring = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = SIZE
	shape.shape = rect
	box.add_child(shape)
	add_child(box)


func used() -> bool:
	return not Engine.is_editor_hint() and Party.has_mark(HeroGateData.open_mark(gate_id))


func take_hit(hit: HitInfo) -> bool:
	var gate := HeroGateData.find(gate_id)
	if used() or hit == null or gate == null:
		return false
	_flash = 1.0
	if hit.field_move != gate.needs:
		Sfx.play_at(&"enemy_block", global_position)
		return false
	Sfx.play_at(&"ui_accept", global_position)
	GameFeel.spark(get_parent(), global_position, Color(1.0, 0.49, 0.71), 20)
	Party.mark(HeroGateData.open_mark(gate_id))
	struck.emit()
	return true


func _process(delta: float) -> void:
	_t += delta
	_flash = maxf(_flash - delta * 3.0, 0.0)
	queue_redraw()


func _draw() -> void:
	var dark := Color(0.07, 0.06, 0.1)
	var c := Color(0.45, 1.0, 0.6) if used() else Color(1.0, 0.49, 0.71)
	if _model == null:
		_draw_plate(dark)
	# A crescent cut into the plate, lit from behind.
	var glow := 0.65 + 0.25 * sin(_t * 3.0) + _flash * 0.4
	draw_circle(Vector2.ZERO, 15.0 + _flash * 8.0, Color(c, 0.14 * glow))
	draw_arc(Vector2(-4, 0), 8.0, -1.2, 1.2, 10, Color(c, minf(glow, 1.0)), 3.0)
	if Engine.is_editor_hint():
		StageDraw.label(self, Vector2(-SIZE.x / 2.0, -20), "%s opens %s" % [name, gate_id], c)


## The flat plate, for a room without a 3D set.
func _draw_plate(dark: Color) -> void:
	draw_rect(Rect2(-SIZE / 2.0, SIZE), dark)
	draw_rect(Rect2(-SIZE / 2.0, SIZE).grow(-1), Color(0.24, 0.22, 0.3))
	draw_rect(Rect2(-SIZE / 2.0 + Vector2(1, 1), Vector2(SIZE.x - 2, 1)), Color(0.42, 0.4, 0.5))
	for p: Vector2 in [Vector2(-10, -12), Vector2(8, -12), Vector2(-10, 10), Vector2(8, 10)]:
		draw_rect(Rect2(p, Vector2(2, 2)), dark)
