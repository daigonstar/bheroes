class_name StasisCanister
extends Node2D
## A canister of the Scar's own air, thrown in an arc. Where it lands it leaves a
## SlowField. A ring on the floor shows where that will be.
##   StasisCanister.lob(parent, from, to, 0.9)

const FIELD_RADIUS := 58.0
const FIELD_LIFE := 4.0

var from := Vector2.ZERO
var to := Vector2.ZERO
var flight := 0.9
var arc := 90.0
var _age := 0.0


static func lob(parent: Node, p_from: Vector2, p_to: Vector2, p_flight := 0.9) -> StasisCanister:
	var c := StasisCanister.new()
	c.from = p_from
	c.to = p_to
	c.flight = p_flight
	c.position = p_from
	c.z_index = 15
	c.add_to_group(&"stasis_canister")
	parent.add_child(c)
	Sfx.play_at(&"star_throw", c.global_position)
	return c


func _physics_process(delta: float) -> void:
	_age += delta
	var t := minf(_age / flight, 1.0)
	position = from.lerp(to, t) + Vector2(0, -arc * 4.0 * t * (1.0 - t))
	if t >= 1.0:
		SlowField.drop(get_parent(), to, FIELD_RADIUS, FIELD_LIFE)
		Sfx.play_at(&"aegis_break", global_position)
		AttackFx.pulse(get_parent(), position, StasisPocket.EMERALD, 46.0)
		queue_free()
	queue_redraw()


func _draw() -> void:
	var t := clampf(_age / flight, 0.0, 1.0)
	var mark := to - position
	draw_arc(mark, FIELD_RADIUS * (1.4 - 0.4 * t), PI, TAU, 24, Color(StasisPocket.EMERALD, 0.3 + 0.5 * t), 1.0)
	draw_set_transform(Vector2.ZERO, _age * 11.0)
	draw_rect(Rect2(-6, -4, 12, 8), Color(0.12, 0.13, 0.16))
	draw_rect(Rect2(-5, -3, 10, 6), Color(0.78, 0.82, 0.86))
	draw_rect(Rect2(-2, -3, 4, 6), StasisPocket.EMERALD)
	draw_set_transform(Vector2.ZERO)
