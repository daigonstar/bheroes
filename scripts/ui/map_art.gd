class_name MapArt
extends RefCounted
## How the ward map and the minimap look: places, marks and the hero, drawn onto
## whatever Control asks. Everything is in whole screen pixels.

const AIR := Color(0.15, 0.14, 0.29)
const AIR_HERE := Color(0.2, 0.2, 0.42)
const ROCK := Color(0.36, 0.32, 0.5)
const FLOOR := Color(0.74, 0.7, 0.92)
const LEDGE := Color(0.56, 0.53, 0.76)
const DARK := Color(0.03, 0.02, 0.06)
const RED := Color(1.0, 0.4, 0.38)
const NEW := Color(1.0, 0.84, 0.4)


## Draws what's been seen of a place. zoom: screen pixels for one stage pixel.
## offset: where the map's (0, 0) is on screen. inside: only this part of the
## stage (the minimap); empty draws all of it.
static func draw_place(on: CanvasItem, place: WardPlace, zoom: float, offset: Vector2, bright: bool, inside := Rect2()) -> void:
	var runs := place.runs(inside)
	for run in runs:
		on.draw_rect(_box(place, run, zoom, offset), AIR_HERE if bright else AIR)
	for run in runs:
		for solid in place.solids:
			var part := solid.intersection(run)
			if part.has_area():
				on.draw_rect(_box(place, part, zoom, offset), ROCK)
	for run in runs:
		for solid in place.solids:
			if solid.position.y >= run.position.y and solid.position.y < run.end.y:
				_line(on, place, solid, run, zoom, offset, FLOOR)
		for ledge in place.ledges:
			if ledge.position.y >= run.position.y and ledge.position.y < run.end.y:
				_line(on, place, ledge, run, zoom, offset, LEDGE)


static func _box(place: WardPlace, part: Rect2, zoom: float, offset: Vector2) -> Rect2:
	var from := (place.to_map(part.position) * zoom + offset).round()
	var to := (place.to_map(part.end) * zoom + offset).round()
	return Rect2(from, (to - from).max(Vector2.ONE))


## The top of a floor or a platform, as far as the run goes.
static func _line(on: CanvasItem, place: WardPlace, block: Rect2, run: Rect2, zoom: float, offset: Vector2, color: Color) -> void:
	var left := maxf(block.position.x, run.position.x)
	var right := minf(block.end.x, run.end.x)
	if right > left:
		var box := _box(place, Rect2(left, block.position.y, right - left, 0.0), zoom, offset)
		on.draw_rect(Rect2(box.position, Vector2(box.size.x, 1.0)), color)


## One mark from WardAtlas.marks(), standing on `at`. time makes new doors blink.
static func draw_mark(on: CanvasItem, kind: WardAtlas.Mark, at: Vector2, color: Color, time: float) -> void:
	at = at.round()
	match kind:
		WardAtlas.Mark.DOOR:
			_door(on, at, Color(0.62, 0.6, 0.78))
		WardAtlas.Mark.DOOR_NEW:
			_door(on, at, NEW if fmod(time, 1.0) < 0.65 else NEW.darkened(0.45))
		WardAtlas.Mark.DOOR_SHUT:
			_door(on, at, RED)
		WardAtlas.Mark.EXIT, WardAtlas.Mark.EXIT_SHUT:
			var c := color if kind == WardAtlas.Mark.EXIT else Color(0.6, 0.6, 0.7)
			on.draw_rect(Rect2(at + Vector2(-4, -8), Vector2(9, 8)), DARK)
			on.draw_rect(Rect2(at + Vector2(-3, -7), Vector2(7, 6)), c)
			for i in 3:  # an arrow pointing out
				on.draw_rect(Rect2(at + Vector2(-1 + i, -6 + i), Vector2(1, 5 - i * 2)), DARK)
		WardAtlas.Mark.QUEST, WardAtlas.Mark.QUEST_READY:
			_diamond(on, at + Vector2(0, -6), 4.0, DARK)
			_diamond(on, at + Vector2(0, -6), 3.0, color)
			if kind == WardAtlas.Mark.QUEST:
				_diamond(on, at + Vector2(0, -6), 1.5, DARK)
		WardAtlas.Mark.FIND:
			on.draw_rect(Rect2(at + Vector2(-2, -4), Vector2(4, 4)), DARK)
			on.draw_rect(Rect2(at + Vector2(-1, -3), Vector2(2, 2)), color)
		WardAtlas.Mark.LOCKED:
			on.draw_rect(Rect2(at + Vector2(-4, -6), Vector2(8, 6)), DARK)
			on.draw_rect(Rect2(at + Vector2(-3, -5), Vector2(6, 4)), color)
			on.draw_rect(Rect2(at + Vector2(-2, -8), Vector2(4, 3)), color, false, 1.0)
			on.draw_rect(Rect2(at + Vector2(-0.5, -4), Vector2(1, 2)), DARK)
		WardAtlas.Mark.RELAY:  # a mast with a light on top
			on.draw_rect(Rect2(at + Vector2(-3, -11), Vector2(7, 11)), DARK)
			on.draw_rect(Rect2(at + Vector2(0, -7), Vector2(1, 7)), color)
			on.draw_rect(Rect2(at + Vector2(-2, -1), Vector2(5, 1)), color)
			on.draw_rect(Rect2(at + Vector2(-1, -10), Vector2(3, 3)), color.lightened(0.4 if fmod(time, 1.2) < 0.6 else 0.0))
		WardAtlas.Mark.HERO_QUEST:
			var pulse := fmod(time, 1.1) / 1.1
			var centre := at + Vector2(0, -6)
			on.draw_arc(centre, 3.0 + pulse * 6.0, 0.0, TAU, 16, Color(color, (1.0 - pulse) * 0.85), 1.0)
			_diamond(on, centre, 4.5, DARK)
			_diamond(on, centre, 3.5, color)
			_diamond(on, centre, 1.5, color.lightened(0.65))


static func _door(on: CanvasItem, at: Vector2, color: Color) -> void:
	on.draw_rect(Rect2(at + Vector2(-2, -5), Vector2(5, 5)), DARK)
	on.draw_rect(Rect2(at + Vector2(-1, -4), Vector2(3, 4)), color)


static func _diamond(on: CanvasItem, at: Vector2, r: float, color: Color) -> void:
	on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), color)


## Where the hero is, in their own colour.
static func draw_hero(on: CanvasItem, at: Vector2, color: Color, time: float) -> void:
	at = at.round()
	var pulse := fmod(time, 1.2) / 1.2
	on.draw_arc(at + Vector2(0, -3), 3.0 + pulse * 5.0, 0.0, TAU, 16, Color(color, 1.0 - pulse), 1.0)
	on.draw_rect(Rect2(at + Vector2(-2, -6), Vector2(5, 6)), DARK)
	on.draw_rect(Rect2(at + Vector2(-1, -5), Vector2(3, 4)), Color.WHITE)
	on.draw_rect(Rect2(at + Vector2(-1, -2), Vector2(3, 1)), color)


## Clamps a pulsing chevron onto the inner border of `box` when `target` is off-screen.
static func draw_edge_arrow(on: CanvasItem, box: Rect2, target: Vector2, color: Color, time: float) -> void:
	var inner := box.grow(-6.0)
	if inner.has_point(target):
		return
	var centre := inner.get_center()
	var delta := target - centre
	if delta.length_squared() < 1.0:
		return
	var half := inner.size * 0.5
	var sx := absf(delta.x) / maxf(half.x, 1.0)
	var sy := absf(delta.y) / maxf(half.y, 1.0)
	var tip := (centre + delta / maxf(sx, sy)).round()
	var dir := delta.normalized()
	var perp := Vector2(-dir.y, dir.x)
	var pulse := 0.78 + 0.22 * sin(time * 6.0)
	var fill := color.lightened(0.25)
	fill.a = pulse
	var back := tip - dir * 5.0
	var outline := PackedVector2Array([tip + dir * 1.0, back - dir * 1.0 + perp * 4.0, back - dir * 1.0 - perp * 4.0])
	var tri := PackedVector2Array([tip, back + perp * 3.0, back - perp * 3.0])
	on.draw_colored_polygon(outline, DARK)
	on.draw_colored_polygon(tri, fill)
