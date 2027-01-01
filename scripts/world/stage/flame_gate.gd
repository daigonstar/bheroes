@tool
class_name FlameGate
extends StaticBody2D
## A thermal / Phase-Weave security barrier that blocks passage until shattered
## by Renji's Flame Dash (a dash move that breaks Aegis). Ordinary slashes and
## ranged waves glance off with sparks, teaching the player which hero ability
## opens the route.

signal opened

@export var size := Vector2(20, 84):
	set(v):
		size = v.max(Vector2(8, 16))
		_rebuild()

var broken := false
var _t := 0.0
var _glint := 0.0
var _hurtbox: Hurtbox
var _hurt_shape: CollisionShape2D
var _body_shape: CollisionShape2D


var _model: StageModel


func _ready() -> void:
	_rebuild()
	StageModel.on(self, func(m: StageModel) -> void:
		_model = m
		for y: float in [0.0, size.y - 6.0]:
			m.block(Rect2(-3, y, size.x + 6, 6), -0.14, 0.4, "metal", Color(0.42, 0.46, 0.6))
			m.block(Rect2(-1, y + 1.5, size.x + 2, 3), -0.17, 0.0, "metal", Color(1.0, 0.56, 0.22)))


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	_glint = maxf(_glint - delta * 5.0, 0.0)
	if not broken or _glint > 0.0:
		queue_redraw()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	_body_shape = get_node_or_null(^"Shape") as CollisionShape2D
	if _body_shape == null:
		_body_shape = CollisionShape2D.new()
		_body_shape.name = "Shape"
		add_child(_body_shape)
	var rect := RectangleShape2D.new()
	rect.size = size
	_body_shape.shape = rect
	_body_shape.position = size * 0.5
	_body_shape.debug_color = Color.TRANSPARENT
	_body_shape.disabled = broken

	if not Engine.is_editor_hint():
		if _hurtbox == null:
			_hurtbox = Hurtbox.new()
			_hurtbox.name = "Hurtbox"
			_hurtbox.collision_layer = Combat.LAYER_ENEMY_HURTBOX
			_hurtbox.collision_mask = 0
			_hurtbox.monitoring = false
			add_child(_hurtbox)
			_hurt_shape = CollisionShape2D.new()
			_hurt_shape.name = "Shape"
			_hurtbox.add_child(_hurt_shape)
		var hrect := RectangleShape2D.new()
		# Slightly wider than the solid post so a dashing hero's hitbox reaches
		# the barrier just before their body collider would stop on it.
		hrect.size = Vector2(size.x + 20.0, size.y)
		_hurt_shape.shape = hrect
		_hurt_shape.position = size * 0.5
		_hurt_shape.disabled = broken

	collision_layer = 0 if broken else 1
	collision_mask = 0
	queue_redraw()


## Called by Hurtbox when an attack overlaps this barrier. Only an Aegis-breaking
## thermal dash melts the lock; other attacks bounce off.
func take_hit(hit: HitInfo) -> bool:
	if broken or hit == null:
		return false
	var center := global_position + size * 0.5
	var dasher := hit.source as HeroController
	var is_thermal_dash := hit.breaks_aegis and dasher != null and dasher.state == HeroController.State.DASH
	if not is_thermal_dash:
		_glint = 1.0
		Sfx.play_at(&"enemy_block", center)
		AttackFx.guard_impact(get_parent(), center, Color(0.4, 0.92, 1.0), 12.0)
		queue_redraw()
		return false
	broken = true
	_glint = 1.0
	collision_layer = 0
	if _body_shape:
		_body_shape.disabled = true
	if _hurt_shape:
		_hurt_shape.disabled = true
	Sfx.play_at(&"aegis_break", center)
	GameFeel.shake(2.2, 0.2)
	GameFeel.spark(get_parent(), center, Color(1.0, 0.55, 0.2), 26)
	GameFeel.spark(get_parent(), center, Color(0.35, 0.95, 1.0), 14)
	AttackFx.flash_light(get_parent(), center, Color(1.0, 0.55, 0.2), 1.8, 96.0, 0.3)
	opened.emit()
	queue_redraw()
	return true


## Restores the barrier to its sealed state.
func reset_gate() -> void:
	broken = false
	_glint = 0.0
	_rebuild()


func _draw() -> void:
	var post_col := Color(0.18, 0.2, 0.28)
	var trim_col := Color(0.95, 0.5, 0.18) if not broken else Color(0.35, 0.28, 0.25)
	if _model == null:
		draw_rect(Rect2(0, 0, size.x, 6), post_col)
		draw_rect(Rect2(0, size.y - 6, size.x, 6), post_col)
		draw_rect(Rect2(2, 2, size.x - 4, 2), trim_col)
		draw_rect(Rect2(2, size.y - 4, size.x - 4, 2), trim_col)
	if broken:
		# Melted emitter stubs at top and bottom so the opened doorway still reads.
		draw_rect(Rect2(size.x * 0.5 - 2, 6, 4, 5), Color(0.55, 0.26, 0.16))
		draw_rect(Rect2(size.x * 0.5 - 2, size.y - 11, 4, 5), Color(0.55, 0.26, 0.16))
		return
	var pulse := 0.72 + 0.2 * sin(_t * 7.0) + _glint * 0.35
	var core := Color(1.0, 0.52, 0.16, clampf(0.32 * pulse, 0.15, 0.75))
	var bar_col := Color(0.4, 0.92, 1.0, clampf(0.75 * pulse, 0.35, 1.0)).lerp(Color.WHITE, _glint * 0.6)
	draw_rect(Rect2(2, 6, size.x - 4, size.y - 12), core)
	for x_off in [4.0, size.x * 0.5, size.x - 4.0]:
		draw_line(Vector2(x_off, 6), Vector2(x_off, size.y - 6), bar_col, 1.5)
	for y in range(14, int(size.y) - 10, 14):
		draw_line(Vector2(2, y), Vector2(size.x - 2, y), Color(1.0, 0.64, 0.24, 0.7), 1.0)
	if Engine.is_editor_hint():
		StageDraw.label(self, Vector2(2, -4), "%s (Flame Dash gate)" % name, Color(1.0, 0.65, 0.25))
