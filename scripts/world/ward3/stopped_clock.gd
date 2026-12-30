@tool
class_name StoppedClock
extends Node2D
## One of Ward-3's clocks. The second hand ticks, and gets nowhere: every second
## it goes back to where it was. Once a mark is there (goes_after: a side quest,
## say) time goes on again. Glowing: a big one made of the Scar's light.

const GLOW := Color("34d399")

@export var radius := 26.0:
	set(v):
		radius = v
		queue_redraw()
@export_range(0, 11) var hour := 5
@export_range(0, 59) var minute := 59
@export var goes_after: StringName = &""
@export var glowing := false

var _t := 0.0


func going() -> bool:
	return not Engine.is_editor_hint() and goes_after != &"" and Party.happened(goes_after)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var on := going()
	var ink := Color(0.14, 0.12, 0.14)
	if glowing:
		ink = Color(GLOW, 0.85)
		draw_circle(Vector2.ZERO, radius, Color(GLOW, 0.12))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(GLOW, 0.55), 1.5)
	elif radius > 14.0:
		draw_circle(Vector2.ZERO, radius + 3.0, Color(0.1, 0.1, 0.13))
		draw_circle(Vector2.ZERO, radius + 1.0, Color(0.42, 0.4, 0.42))
		draw_circle(Vector2.ZERO, radius - 1.0, Color(0.93, 0.9, 0.8) if on else Color(0.74, 0.78, 0.72))
	else:
		# Sits over the painted stopped_clock sprite: keep the face subtle so the sprite art shows through.
		draw_circle(Vector2.ZERO, radius - 1.0, Color(0.88, 0.92, 0.86, 0.35) if on else Color(0.6, 0.78, 0.72, 0.22))
	for i in 12:
		var way := Vector2.from_angle(TAU * i / 12.0)
		draw_line(way * radius * 0.88, way * radius * (0.7 if i % 3 == 0 else 0.78), ink, 2.0 if i % 3 == 0 else 1.0)
	var seconds := _t if on else 0.0
	var minutes := minute + seconds / 60.0
	_hand((hour + minutes / 60.0) / 12.0, 0.5, 3.0, ink)
	_hand(minutes / 60.0, 0.76, 2.0, ink)
	# A tick that lets go again, or a real one.
	var step := floorf(_t) if on else 58.0 + clampf(sin(fposmod(_t, 1.0) * PI) * 1.4, 0.0, 1.0)
	_hand(step / 60.0, 0.8, 1.0, Color(0.85, 0.25, 0.2) if not glowing else Color(0.85, 1.0, 0.94))
	draw_circle(Vector2.ZERO, 2.0, ink)


func _hand(turn: float, long: float, thick: float, color: Color) -> void:
	draw_line(Vector2.ZERO, Vector2.from_angle(turn * TAU - PI / 2.0) * radius * long, color, thick)
