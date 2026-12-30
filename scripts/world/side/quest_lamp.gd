@tool
class_name QuestLamp
extends Interactable
## A paper lantern to light with Up. Leaves its mark, and stays lit.

@export var mark_id: StringName = &""
## How far above the node the lantern hangs.
@export var hang := 96.0:
	set(v):
		hang = v
		queue_redraw()

var _glow: PointLight2D
var _t := 0.0
var _model: StageModel


func _ready() -> void:
	super()
	if not Engine.is_editor_hint() and lit():
		_shine(1.0)
	StageModel.on(self, _build)


func _build(m: StageModel) -> void:
	_model = m
	var paper := Color(0.95, 0.5, 0.26)
	var ribs := []
	for row: Array in [[-10, 5], [-6, 8], [-2, 9], [2, 9], [6, 8], [10, 5]]:
		ribs.append([row[0], row[1]])
	m.turned(Vector2(0, -hang), ribs, 0.12, "concrete", paper, 12)
	for y in [-14, 11]:
		m.turned(Vector2(0, -hang), [[y - 0.1, 0.2], [y, 5.6], [y + 3, 5.6], [y + 3.1, 0.2]], 0.12, "metal", Color(0.16, 0.12, 0.16), 12)
	m.block(Rect2(-0.6, -hang - 40, 1.2, 28), 0.11, 0.13, "metal", Color(0.2, 0.18, 0.22))


func lit() -> bool:
	return not Engine.is_editor_hint() and Party.has_mark(mark_id)


func usable() -> bool:
	return not lit()


func _use() -> void:
	if Party.mark(mark_id):
		Sfx.play(&"pickup")
		GameFeel.spark(get_parent(), global_position + Vector2(0, -hang), Color(1.0, 0.7, 0.35), 18)
		_shine(0.0)
		create_tween().tween_property(_glow, ^"energy", 1.0, 0.6)


func _shine(energy: float) -> void:
	_glow = PointLight2D.new()
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(0, 0, 0, 1))
	tex.gradient = g
	_glow.texture = tex
	_glow.color = Color(1.0, 0.66, 0.34)
	_glow.energy = energy
	_glow.position = Vector2(0, -hang + 10)
	add_child(_glow)


func _process(delta: float) -> void:
	super(delta)
	_t += delta
	if lit():
		queue_redraw()


func _draw() -> void:
	super()
	var on := lit()
	var top := Vector2(0, -hang)
	var body := Color(1.0, 0.62, 0.3) if on else Color(0.34, 0.24, 0.24)
	if _model:
		if on:  # the light inside it
			draw_circle(top, 24.0, Color(1.0, 0.6, 0.25, 0.12 + 0.03 * sin(_t * 5.0)))
			draw_circle(top, 8.0, Color(1.0, 0.72, 0.36, 0.55))
		return
	draw_line(top + Vector2(0, -26), top + Vector2(0, -11), Color(0.08, 0.06, 0.1), 1.0)
	if on:
		draw_circle(top, 24.0, Color(1.0, 0.6, 0.25, 0.12 + 0.03 * sin(_t * 5.0)))
	for row: Array in [[-10, 5], [-6, 8], [-2, 9], [2, 9], [6, 8], [10, 5]]:
		var w: float = row[1]
		draw_rect(Rect2(top.x - w, top.y + row[0] - 2, w * 2, 3), body if int(row[0]) % 4 else body.lightened(0.16))
		draw_rect(Rect2(top.x - w, top.y + row[0] + 1, w * 2, 1), body.darkened(0.35))
	draw_rect(Rect2(top.x - 5, top.y - 14, 10, 3), Color(0.1, 0.07, 0.1))
	draw_rect(Rect2(top.x - 5, top.y + 12, 10, 3), Color(0.1, 0.07, 0.1))
