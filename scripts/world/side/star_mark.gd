@tool
class_name StarMark
extends QuestSwitch
## Writing only Astral Sight can show: a constellation scratched on a wall. Before
## that it can't be read, only glimpsed. Reading it leaves its mark, for a side
## quest step.


func _ready() -> void:
	style = "none"
	accent = AstralSight.STAR
	super()


func usable() -> bool:
	return AstralSight.awake() and not used()


func _process(delta: float) -> void:
	super(delta)
	queue_redraw()


func _draw() -> void:
	super()
	var t := Time.get_ticks_msec() / 1000.0
	var points := PackedVector2Array([Vector2(-20, -58), Vector2(-8, -76), Vector2(6, -66), Vector2(20, -82), Vector2(12, -50)])
	if not Engine.is_editor_hint() and not AstralSight.awake():
		if sin(t * 1.7 + position.x) > 0.85:
			AstralSight.draw_star(self, points[2], 3.0, 0.5)
		return
	for i in points.size() - 1:
		draw_line(points[i], points[i + 1], Color(AstralSight.GOLD, 0.8 if used() else 0.35), 1.0)
	for i in points.size():
		AstralSight.draw_star(self, points[i], 5.0 + sin(t * 3.0 + i * 2.0), 1.0 if used() else 0.7)
