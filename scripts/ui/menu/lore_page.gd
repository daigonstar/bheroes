class_name LorePage
extends MenuPage
## Every note, log and plaque read so far.

const ROW_H := 14.0
const ROWS := 18
const LIST_W := 212.0

var index := 0


func _init() -> void:
	super()
	title = "LORE"


func enter() -> void:
	index = clampi(index, 0, maxi(Party.found_lore_entries().size() - 1, 0))
	queue_redraw()


func handle_input() -> bool:
	var count := Party.found_lore_entries().size()
	if step_y() != 0 and count > 0:
		index = wrapi(index + step_y(), 0, count)
		Sfx.play(&"ui_move")
		queue_redraw()
	return false


func _draw() -> void:
	var entries := Party.found_lore_entries()
	var at := AREA.position
	text(at + Vector2(0, 8), "FOUND  %d / %d" % [entries.size(), Party.lore_items.size()], DIM)
	if entries.is_empty():
		text(at + Vector2(0, 28), "Nothing found yet.", BODY)
		text(at + Vector2(0, 42), "Search the wards for old notes, logs and plaques.", DIM)
		return
	var top := at.y + 16
	var first := first_row(index, ROWS, entries.size())
	for i in range(first, mini(first + ROWS, entries.size())):
		var y := top + (i - first) * ROW_H
		if i == index:
			cursor(Rect2(at.x, y, LIST_W, ROW_H), entries[i].accent)
		text(Vector2(at.x + 8, y + 10), entries[i].title, Color.WHITE if i == index else BODY, LIST_W - 12)
	scroll_bar(Vector2(at.x + LIST_W + 2, top), ROWS * ROW_H, first, ROWS, entries.size())
	var entry := entries[index]
	var page := Rect2(at.x + LIST_W + 14, at.y, AREA.size.x - LIST_W - 14, AREA.size.y)
	box(page)
	var x := page.position.x + 12
	var w := page.size.x - 24
	text(Vector2(x, at.y + 18), entry.title, entry.accent.lightened(0.25), w)
	text(Vector2(x, at.y + 32), "%s  -  %s" % [entry.category.to_upper(), entry.location], DIM, w)
	draw_rect(Rect2(x, at.y + 40, w, 1), LINE)
	paragraph(entry.body, Vector2(x, at.y + 58), w)
