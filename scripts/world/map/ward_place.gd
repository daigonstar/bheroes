class_name WardPlace
extends RefCounted
## One place on the ward map: the main route, a side area or a room behind a
## door. It knows which parts of it have been on screen. WardAtlas makes them
## from the stage's own nodes, so there is no separate map to keep up to date.

## The map fills in one cell at a time. A screen is 4 x 3 of them.
const CELL := Vector2(160, 120)

## How a save remembers it: the node's path in the stage, or "main".
var key := ""
var title := ""
## Where it is in the stage.
var rect := Rect2()
## Where its top left corner goes on the map, in stage pixels.
var at := Vector2.ZERO
## Cells are counted from here, so a place that's moved keeps its map.
var anchor := Vector2.ZERO
## The floors, walls and platforms in it.
var solids: Array[Rect2] = []
var ledges: Array[Rect2] = []
## Cells that have been on screen: {Vector2i: true}.
var seen: Dictionary[Vector2i, bool] = {}


func visited() -> bool:
	return not seen.is_empty()


## A point of the stage, on the map.
func to_map(point: Vector2) -> Vector2:
	return point - rect.position + at


func cell_of(point: Vector2) -> Vector2i:
	return Vector2i(((point - anchor) / CELL).floor())


## The part of a cell that's inside the place, in the stage.
func cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(anchor + Vector2(cell) * CELL, CELL).intersection(rect)


func has_seen(point: Vector2) -> bool:
	return seen.has(cell_of(point))


## Fills in every cell whose middle is in view. True if any were new.
func look(view: Rect2) -> bool:
	var part := view.intersection(rect)
	if not part.has_area():
		return false
	var fresh := false
	var first := cell_of(part.position)
	var last := cell_of(part.end)
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var cell := Vector2i(x, y)
			if seen.has(cell):
				continue
			var box := cell_rect(cell)
			if box.has_area() and part.has_point(box.get_center()):
				seen[cell] = true
				fresh = true
	return fresh


## The seen cells as rows of neighbours, so drawing them takes fewer pieces.
func runs(inside := Rect2()) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for cell in seen:
		if seen.has(cell + Vector2i.LEFT):
			continue
		var end := cell
		while seen.has(end + Vector2i.RIGHT):
			end += Vector2i.RIGHT
		var box := cell_rect(cell).merge(cell_rect(end))
		if inside.has_area():
			box = box.intersection(inside)
		if box.has_area():
			out.append(box)
	return out


## The seen cells as a short text for the save: "x,y,width,height:bits".
func pack() -> String:
	if seen.is_empty():
		return ""
	var box := Rect2i(seen.keys()[0], Vector2i.ONE)
	for cell in seen:
		box = box.merge(Rect2i(cell, Vector2i.ONE))
	var bits := PackedByteArray()
	bits.resize(ceili(box.get_area() / 8.0))
	for cell in seen:
		var i := (cell.y - box.position.y) * box.size.x + cell.x - box.position.x
		bits[i / 8] |= 1 << (i % 8)
	return "%d,%d,%d,%d:%s" % [box.position.x, box.position.y, box.size.x, box.size.y, Marshalls.raw_to_base64(bits)]


## The other way round. Anything that can't be read is left unexplored.
func unpack(text: String) -> void:
	var head := text.get_slice(":", 0).split(",")
	if head.size() != 4:
		return
	var box := Rect2i(int(head[0]), int(head[1]), int(head[2]), int(head[3]))
	if box.size.x <= 0 or box.size.y <= 0:
		return
	var bits := Marshalls.base64_to_raw(text.get_slice(":", 1))
	for i in mini(bits.size() * 8, box.get_area()):
		if bits[i / 8] & (1 << (i % 8)):
			var cell := box.position + Vector2i(i % box.size.x, i / box.size.x)
			if cell_rect(cell).has_area():  # the place may have got smaller
				seen[cell] = true
