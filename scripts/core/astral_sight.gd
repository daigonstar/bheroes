class_name AstralSight
extends RefCounted
## Astral Sight: what Astrella leaves with the crew at the end of Chapter 3.
## With its mark, star platforms can be stood on (scripts/world/side/
## star_platform.gd), star marks can be read (star_mark.gd), and an enemy shows
## a weak point while it winds up (scripts/enemies/enemy.gd).

const MARK := &"astral_sight"
const STAR := Color(0.86, 0.74, 1.0)
const GOLD := Color(1.0, 0.9, 0.62)


static func awake() -> bool:
	return not Engine.is_editor_hint() and Party.has_mark(MARK)


## A four-pointed star, r px from its middle to a tip.
static func draw_star(on: CanvasItem, at: Vector2, r: float, alpha := 1.0) -> void:
	var thin := r * 0.22
	var pts := PackedVector2Array()
	for i in 8:
		pts.append(at + Vector2.from_angle(i * PI / 4.0 - PI / 2.0) * (r if i % 2 == 0 else thin))
	on.draw_circle(at, r * 0.8, Color(STAR, 0.16 * alpha))
	on.draw_colored_polygon(pts, Color(GOLD, 0.95 * alpha))
	on.draw_rect(Rect2(at - Vector2.ONE, Vector2(2, 2)), Color(1, 1, 1, alpha))
