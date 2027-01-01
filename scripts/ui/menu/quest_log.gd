class_name QuestLog
extends MenuPage
## The side quest page of the pause menu: every quest you've been given and how
## far it is, then the collectables of each ward and the ways in that nobody
## could open yet (docs/dev/hero-secrets.md).

const ROW_H := 14.0
const ROWS := 18
const LIST_W := 212.0
const DETAILS_W := AREA.size.x - LIST_W - 38.0
## Room for a set's items, between the heading and the bottom of the box.
const DETAILS_H := AREA.size.y - 58.0

var index := 0
var _rows: Array[Dictionary] = []
## Which page of a long set of collectables is showing, and where each page starts.
var _leaf := 0
var _leaves: Array[int] = [0]


func _init() -> void:
	super()
	title = "QUESTS"


func enter() -> void:
	_rows = rows()
	index = clampi(index, 0, maxi(_rows.size() - 1, 0))
	_open_row()


## What the list shows: {"quest": QuestData}, {"set": name, "ward": id}
## or {"gates": [HeroGateData]}, the ones met so far in one ward.
func rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in Party.quests_active:
		if Party.get_quest(id):
			out.append({"quest": Party.get_quest(id)})
	for id in Party.quests_done:
		if Party.get_quest(id):
			out.append({"quest": Party.get_quest(id)})
	for m in MissionData.all():
		var sets: Array[String] = []
		for c: CollectableData in Party.collectables.values():
			if c.ward == m.id and c.kind != CollectableData.Kind.MEMORY and not sets.has(c.set_name):
				sets.append(c.set_name)
		sets.sort()
		for s in sets:
			if Party.set_count(s, m.id).x > 0:
				out.append({"set": s, "ward": m.id, "place": m.title})
		var met := HeroGateData.all().filter(func(g: HeroGateData) -> bool:
			return g.ward == m.id and Party.has_mark(HeroGateData.seen_mark(g.id)))
		if not met.is_empty():
			out.append({"gates": met, "place": m.title})
	return out


func handle_input() -> bool:
	if step_y() != 0 and not _rows.is_empty():
		index = wrapi(index + step_y(), 0, _rows.size())
		Sfx.play(&"ui_move")
		_open_row()
	elif step_group() != 0 and _leaves.size() > 1:
		_leaf = wrapi(_leaf + step_group(), 0, _leaves.size())
		Sfx.play(&"ui_move")
		queue_redraw()
	return false


func hints() -> Array:
	return [["pad_rb", "X", "MORE"]] if _leaves.size() > 1 else []


func _open_row() -> void:
	_leaf = 0
	_leaves = [0]
	if not _rows.is_empty() and _rows[index].has("set"):
		_leaves = leaves(set_items(_rows[index]))
	queue_redraw()


## The collectables of a list row, in order.
func set_items(row: Dictionary) -> Array[CollectableData]:
	var out: Array[CollectableData] = []
	for c: CollectableData in Party.collectables.values():
		if c.set_name == row.set and c.ward == row.ward and c.kind != CollectableData.Kind.MEMORY:
			out.append(c)
	return out


## Cuts a set into pages that fit the box: the index each page starts at.
func leaves(items: Array[CollectableData]) -> Array[int]:
	var out: Array[int] = [0]
	var y := 0.0
	for i in items.size():
		var h := item_height(items[i])
		if y + h > DETAILS_H and y > 0.0:
			out.append(i)
			y = 0.0
		y += h
	return out


## How far down the next one starts.
func item_height(c: CollectableData) -> float:
	if not Party.has_mark(c.id):
		return 14.0
	return 16.0 + get_theme_default_font().get_multiline_string_size(c.body, HORIZONTAL_ALIGNMENT_LEFT, DETAILS_W, 8).y


func _draw() -> void:
	var at := AREA.position
	text(at + Vector2(0, 8), "%d DONE   %d OPEN" % [Party.quests_done.size(), Party.quests_active.size()], DIM)
	if _rows.is_empty():
		text(at + Vector2(0, 28), "Nobody has asked for anything yet.", BODY)
		text(at + Vector2(0, 42), "Look for a diamond over someone's head, and take the alleys.", DIM)
		return
	var top := at.y + 16.0
	var first := first_row(index, ROWS, _rows.size())
	for i in range(first, mini(first + ROWS, _rows.size())):
		_draw_row(_rows[i], Vector2(at.x, top + (i - first) * ROW_H), i == index)
	scroll_bar(Vector2(at.x + LIST_W + 2, top), ROWS * ROW_H, first, ROWS, _rows.size())
	var page := Rect2(at.x + LIST_W + 14, at.y, AREA.size.x - LIST_W - 14, AREA.size.y)
	box(page)
	_draw_details(_rows[index], page.position + Vector2(12, 10), page.size.x - 24)


func _draw_row(row: Dictionary, at: Vector2, chosen: bool) -> void:
	if chosen:
		cursor(Rect2(at, Vector2(LIST_W, ROW_H)), GOLD)
	var name: String
	var note: String
	var done := false
	if row.has("quest"):
		var quest: QuestData = row.quest
		done = Party.quests_done.has(quest.id)
		name = quest.title
		note = "done" if done else ("ready" if Party.quest_ready(quest.id) else "")
	elif row.has("gates"):
		var shut: Array = row.gates.filter(func(g: HeroGateData) -> bool: return not Party.has_mark(HeroGateData.open_mark(g.id)))
		var now := shut.filter(func(g: HeroGateData) -> bool: return HeroGateData.opener(g.needs) != null)
		name = "Ways in"
		note = "open now" if not now.is_empty() else ("%d shut" % shut.size() if not shut.is_empty() else "all open")
		done = shut.is_empty()
	else:
		var n := Party.set_count(row.set, row.ward)
		name = row.set
		note = "%d / %d" % [n.x, n.y]
		done = n.x == n.y
	var name_w := LIST_W - 14.0 - (text_width(note) + 6.0 if note != "" else 0.0)
	text(at + Vector2(8, 10), name, Color(0.62, 0.85, 0.68) if done else Color.WHITE, name_w)
	text(at + Vector2(LIST_W - 4 - text_width(note), 10), note, Color(0.6, 1.0, 0.7) if done else GOLD)


func _draw_details(row: Dictionary, at: Vector2, width: float) -> void:
	var y := at.y + 8.0
	if row.has("quest"):
		var quest: QuestData = row.quest
		var done := Party.quests_done.has(quest.id)
		text(Vector2(at.x, y), quest.title, GOLD, width)
		text(Vector2(at.x, y + 12), "%s  -  %s" % [quest.giver, quest.place], DIM, width)
		draw_rect(Rect2(at.x, y + 18, width, 1), Color(1, 1, 1, 0.12))
		y = paragraph(quest.ending if done and quest.ending != "" else quest.summary, Vector2(at.x, y + 32), width) + 8.0
		for step in quest.steps:
			var p := Party.step_progress(step)
			var ok := done or p.x == p.y
			draw_rect(Rect2(at.x, y - 7, 7, 7), Color(0.6, 1.0, 0.7) if ok else DIM, ok)
			var line := step.text + ("  %d / %d" % [p.x, p.y] if p.y > 1 and not ok else "")
			y = paragraph(line, Vector2(at.x + 13, y), width - 13, DIM if ok else BODY) + 4.0
		if not done and Party.quest_ready(quest.id):
			text(Vector2(at.x, y + 4), "Go back to %s." % quest.giver, GOLD, width)
	elif row.has("gates"):
		text(Vector2(at.x, y), "Ways in", GOLD, width)
		text(Vector2(at.x, y + 12), row.place, DIM, width)
		draw_rect(Rect2(at.x, y + 18, width, 1), Color(1, 1, 1, 0.12))
		y += 32.0
		for g: HeroGateData in row.gates:
			var open := Party.has_mark(HeroGateData.open_mark(g.id))
			var hero := HeroGateData.opener(g.needs)
			y = paragraph("%s  -  %s" % [g.title, g.place], Vector2(at.x, y), width, DIM if open else Color.WHITE) + 2.0
			if open:
				text(Vector2(at.x, y), "Open.", Color(0.6, 1.0, 0.7))
				y += 15.0
				continue
			y = paragraph(g.hint, Vector2(at.x, y), width)
			text(Vector2(at.x, y), "%s can open this now." % hero.display_name if hero else "Nobody in the crew can open this yet.", hero.accent if hero else DIM, width)
			y += 16.0
	else:
		text(Vector2(at.x, y), row.set, GOLD, width)
		if _leaves.size() > 1:
			text(Vector2(at.x, y), "%d / %d" % [_leaf + 1, _leaves.size()], DIM, width, HORIZONTAL_ALIGNMENT_RIGHT)
		text(Vector2(at.x, y + 12), row.place, DIM, width)
		draw_rect(Rect2(at.x, y + 18, width, 1), Color(1, 1, 1, 0.12))
		y += 32.0
		var items := set_items(row)
		var end: int = _leaves[_leaf + 1] if _leaf + 1 < _leaves.size() else items.size()
		for c in items.slice(_leaves[_leaf], end):
			var found := Party.has_mark(c.id)
			text(Vector2(at.x, y), c.title if found else "?  ?  ?", c.color.lightened(0.2) if found else DIM, width)
			y = paragraph(c.body, Vector2(at.x, y + 11), width) + 5.0 if found else y + 14.0
