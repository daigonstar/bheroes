class_name SuperBurst
extends Node2D
## What a super looks like, whoever it belongs to: the world goes dark behind the
## fighters while the hero winds up, then the blow fills everything it can hit
## with cuts in the hero's own colour. HeroController starts it with begin() and
## calls strike() when the blow lands.

const DARK := Color(0.02, 0.0, 0.05, 0.62)
const DARK_IN := 0.12
const STRIKE_TIME := 0.5
## If the blow never comes (the hero was stopped), the dark lifts by itself.
const LONGEST := 2.0

var color := Color.WHITE
## What the super can hit, around this node.
var reach := Rect2(-150, -130, 300, 134)
## A beam has its own look: only the dark and the ground.
var cuts := true

var _age := 0.0
var _struck := -1.0
var _dark := Polygon2D.new()


static func begin(parent: Node, at: Vector2, p_color: Color, p_reach: Rect2, p_cuts := true) -> SuperBurst:
	var b := SuperBurst.new()
	b.position = at
	b.color = p_color
	b.reach = p_reach
	b.cuts = p_cuts
	b.z_index = 18
	parent.add_child(b)
	return b


func _ready() -> void:
	_dark.polygon = PackedVector2Array([Vector2(-900, -700), Vector2(900, -700), Vector2(900, 500), Vector2(-900, 500)])
	_dark.color = Color(DARK, 0.0)
	_dark.z_as_relative = false
	_dark.z_index = -1  # behind everybody who's fighting
	add_child(_dark)


func strike() -> void:
	if _struck < 0.0:
		_struck = 0.0
		AttackFx.flash_light(get_parent(), position + reach.get_center(), color, 2.4, 170.0, 0.35)


func _process(delta: float) -> void:
	_age += delta
	if _struck >= 0.0:
		_struck += delta
	elif _age > LONGEST:
		_struck = STRIKE_TIME * 0.6
	var lifting := clampf(_struck / STRIKE_TIME, 0.0, 1.0)
	_dark.color.a = DARK.a * clampf(_age / DARK_IN, 0.0, 1.0) * (1.0 - lifting)
	queue_redraw()
	if _struck >= STRIKE_TIME:
		queue_free()


func _draw() -> void:
	if _struck < 0.0:
		return
	var t := clampf(_struck / STRIKE_TIME, 0.0, 1.0)
	var fade := 1.0 - t * t
	# The ground lights up along the whole reach.
	var wide := reach.size.x * minf(t * 4.0, 1.0)
	draw_rect(Rect2(reach.get_center().x - wide / 2.0, -3.0, wide, 3.0), Color(color, 0.8 * fade))
	draw_rect(Rect2(reach.get_center().x - wide / 2.0, -2.0, wide, 1.0), Color(1, 1, 1, fade))
	if not cuts:
		return
	# Five long cuts through the middle, one after another.
	var middle := reach.get_center()
	for i in 5:
		var own := clampf(t * 2.6 - i * 0.16, 0.0, 1.0)
		if own <= 0.0:
			continue
		var way := Vector2.RIGHT.rotated([-0.5, 0.35, -0.15, 0.95, -1.0][i])
		var half: float = reach.size.x * [0.62, 0.58, 0.66, 0.4, 0.42][i] * minf(own * 3.0, 1.0)
		var thick: float = [13.0, 11.0, 15.0, 9.0, 9.0][i] * (1.0 - own)
		_cut(middle + Vector2(0, [-6, 4, 10, 0, -4][i]), way * half, thick, color)
		_cut(middle + Vector2(0, [-6, 4, 10, 0, -4][i]), way * half * 0.94, thick * 0.4, Color.WHITE)


## A cut: thick in the middle and pointed at both ends.
func _cut(at: Vector2, half: Vector2, thick: float, c: Color) -> void:
	if thick < 0.5:
		return
	var side := half.normalized().orthogonal() * thick * 0.5
	draw_colored_polygon(PackedVector2Array([at - half, at + side, at + half, at - side]), c)
