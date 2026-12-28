@tool
class_name FrozenRain
extends Node2D
## Rain that has stopped on its way down. The drops hang where they were. Whoever
## walks through them knocks them loose, and they are back a while later, because
## for the rain no time has passed. Place it at the left end of the stretch, on
## the ground. Give the StageZone there rain = false.

const DROPS_PER_100 := 5.0
const TOUCH := Vector2(15, 40)
const COMES_BACK := 5.0

@export var width := 1600.0:
	set(v):
		width = maxf(v, 100.0)
		queue_redraw()
## How far up and down from the node it hangs.
@export var above := 330.0
@export var below := 20.0

var _drops := PackedVector2Array()
var _loose := {}  ## drop number: seconds since it was knocked loose
var _hero: Node2D


func _ready() -> void:
	z_index = 7
	var rng := RandomNumberGenerator.new()
	rng.seed = 1117
	for i in int(width / 100.0 * DROPS_PER_100 * (above + below) / 100.0):
		_drops.append(Vector2(rng.randf() * width, rng.randf_range(-above, below)))


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	for i: int in _loose.keys():
		_loose[i] += delta
		if _loose[i] > COMES_BACK:
			_loose.erase(i)
	if not is_instance_valid(_hero):
		_hero = get_tree().get_first_node_in_group(&"hero") as Node2D
	if _hero:
		var body := Rect2(to_local(_hero.global_position) - Vector2(TOUCH.x, TOUCH.y * 2.0), TOUCH * 2.0)
		if body.position.x < width and body.end.x > 0.0:
			for i in _drops.size():
				if body.has_point(_drops[i]) and not _loose.has(i):
					_loose[i] = 0.0
	queue_redraw()


func _draw() -> void:
	var view := Rect2(Vector2(0, -above), Vector2(width, above + below))
	if not Engine.is_editor_hint():
		view = get_viewport_transform().affine_inverse() * get_viewport_rect()
		view.position -= global_position
		view = view.grow(10.0)
	for i in _drops.size():
		var at := _drops[i]
		if not view.has_point(at):
			continue
		var size := 5.0 + float(i % 4)
		if _loose.has(i):
			var t: float = _loose[i]
			var fallen := at + Vector2(0, 420.0 * t * t)
			if t < 0.8 and fallen.y < 0.0:
				draw_line(fallen, fallen + Vector2(1, size + 6.0), Color(0.75, 0.95, 0.9, 0.7), 1.0)
			elif t > COMES_BACK - 0.5:
				draw_line(at, at + Vector2(1, size), Color(StasisPocket.PALE, (t - COMES_BACK + 0.5)), 1.0)
			continue
		draw_line(at, at + Vector2(1, size), Color(0.72, 0.92, 0.88, 0.5), 1.0)
		draw_rect(Rect2(at + Vector2(0, size), Vector2(2, 2)), Color(StasisPocket.PALE, 0.85))
	if Engine.is_editor_hint():
		StageDraw.label(self, Vector2(4, -above - 6), "%s (rain, stopped)" % name, StasisPocket.EMERALD)
