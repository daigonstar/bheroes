@tool
class_name DockFire
extends Node2D
## A fire that burns where you put it, for the look and the light only: it
## doesn't hurt. Stand it on the floor and set its size. For fire that burns
## the hero, use a FireJet.

const SHEET := "res://assets/textures/dock19/flames.png"
const FRAMES := 8
const FPS := 11.0
## One picture pixel is two game pixels, like everything else in the stage.
const PIXEL := 2.0

@export var size := Vector2(96, 56):
	set(v):
		size = v.max(Vector2(16, 12))
		queue_redraw()
## How strongly it lights the people near it.
@export_range(0.0, 2.0, 0.05) var glow := 0.8

static var _sheet: Texture2D

var _t := 0.0
var _light: PointLight2D


func _ready() -> void:
	_t = fposmod(global_position.x * 0.013, 1.0)  # neighbours don't flicker in step
	if Engine.is_editor_hint() or glow <= 0.0:
		return
	_light = PointLight2D.new()
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color.BLACK)
	tex.gradient = g
	_light.texture = tex
	_light.texture_scale = clampf(size.x / 40.0, 1.6, 4.0)
	_light.color = Color(1.0, 0.55, 0.24)
	_light.position = Vector2(size.x * 0.5, -size.y * 0.6)
	add_child(_light)


func _process(delta: float) -> void:
	_t += delta
	if _light:
		_light.energy = glow * (0.85 + 0.1 * sin(_t * 9.0) + 0.07 * sin(_t * 23.0))
	queue_redraw()


func _draw() -> void:
	draw_flames(self, Rect2(0, -size.y, size.x, size.y), _t, 1.0)
	if Engine.is_editor_hint():
		draw_rect(Rect2(0, -size.y, size.x, size.y), Color(1.0, 0.6, 0.3, 0.6), false, 1.0)


## Fills a box with flames on any canvas item. The picture is never squashed:
## a lower fire sinks into the floor, a narrow one is cut at its side.
static func draw_flames(on: CanvasItem, box: Rect2, time: float, alpha: float) -> void:
	if box.size.x < 1.0 or box.size.y < 1.0:
		return
	if _sheet == null:
		_sheet = load(SHEET)
	if _sheet == null:
		return
	var w := _sheet.get_width() / float(FRAMES)
	var full := _sheet.get_height()
	var h := minf(full, box.size.y / PIXEL)
	var frame := int(time * FPS) % FRAMES
	var x := 0.0
	while x < box.size.x:
		var part := minf(w, (box.size.x - x) / PIXEL)
		# Tall fires are two rows: the picture's solid foot repeats underneath.
		on.draw_texture_rect_region(_sheet, Rect2(box.position.x + x, box.position.y, part * PIXEL, h * PIXEL),
			Rect2(frame * w, 0, part, h), Color(1, 1, 1, alpha))
		var y := h * PIXEL
		while y < box.size.y:
			var more := minf(16.0, (box.size.y - y) / PIXEL)
			on.draw_texture_rect_region(_sheet, Rect2(box.position.x + x, box.position.y + y, part * PIXEL, more * PIXEL),
				Rect2(frame * w, full - 16.0, part, more), Color(1, 1, 1, alpha))
			y += more * PIXEL
		x += part * PIXEL
