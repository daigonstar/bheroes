@tool
class_name RiftTear
extends Node2D
## A crack in the air, in the Scar's emerald. Open and close it from a fight or a
## scene, or leave open_at_start on for one that just hangs there. The node is at
## its lower end.

@export var tall := 96.0:
	set(v):
		tall = v
		queue_redraw()
@export var wide := 26.0
@export var open_at_start := true

var _open := 0.0
var _t := 0.0


func _ready() -> void:
	_open = 1.0 if open_at_start or Engine.is_editor_hint() else 0.0


func open(seconds := 0.35) -> void:
	Sfx.play_at(&"aegis_break", global_position)
	create_tween().tween_property(self, ^"_open", 1.0, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func close(seconds := 0.3) -> void:
	create_tween().tween_property(self, ^"_open", 0.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _process(delta: float) -> void:
	_t += delta
	if _open > 0.0:
		queue_redraw()


func _draw() -> void:
	if _open <= 0.01:
		return
	var glow := StasisPocket.EMERALD
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	const STEPS := 9
	for i in STEPS + 1:
		var k := float(i) / STEPS
		var half := sin(k * PI) * wide * 0.5 * _open
		var jag := (3.0 if i % 2 == 0 else -3.0) + sin(_t * 3.0 + i * 1.9) * 1.5
		left.append(Vector2(-half + jag, -tall * k))
		right.append(Vector2(half + jag, -tall * k))
	var edge := left.duplicate()
	right.reverse()
	edge.append_array(right)
	for i in STEPS:  # in strips: a jagged outline can't always be filled in one go
		var j := edge.size() - 1 - i
		var strip := PackedVector2Array([edge[i], edge[i + 1], edge[j - 1], edge[j]])
		if absf(strip[0].x - strip[3].x) + absf(strip[1].x - strip[2].x) > 1.0:
			draw_line((strip[0] + strip[3]) / 2.0, (strip[1] + strip[2]) / 2.0, Color(glow, 0.3), wide * _open)
			draw_line((strip[0] + strip[3]) / 2.0, (strip[1] + strip[2]) / 2.0, Color(0.02, 0.08, 0.07), maxf(absf(strip[1].x - strip[2].x), 1.0))
	edge.append(edge[0])
	draw_polyline(edge, glow, 2.0)
	draw_polyline(edge, Color(0.85, 1.0, 0.94, 0.7), 1.0)
	for i in 6:
		var k := fmod(_t * 0.35 + i / 6.0, 1.0)
		var out := (wide * 0.5 + 14.0 * k) * (1.0 if i % 2 == 0 else -1.0) * _open
		draw_rect(Rect2(out, -tall * (0.15 + 0.13 * i), 2, 3), Color(0.8, 1.0, 0.92, 1.0 - k))
