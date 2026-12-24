class_name QuestLog
extends Control
## The side quest page of the pause menu: every quest you've been given and how
## far it is, then the collectables of each ward and the ways in it that nobody
## could open yet. The equip menu opens it.
## Up / Down to move, B / Esc to go back.

signal closed

const PANEL := Rect2(80, 40, 480, 270)
const ROW_H := 14.0
const ROWS := 14
const GOLD := Color(1.0, 0.78, 0.4)
const DIM := Color(0.55, 0.53, 0.68)
const BODY := Color(0.86, 0.84, 0.94)
const DISPLAY_FONT := preload("res://assets/fonts/BarlowCondensed-BoldItalic.ttf")

var is_open := false
var index := 0
var _rows: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func open() -> void:
	is_open = true
	visible = true
	_rows = rows()
	index = clampi(index, 0, maxi(_rows.size() - 1, 0))
	queue_redraw()


func close() -> void:
	is_open = false
	visible = false
	closed.emit()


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


## The menu calls this each frame while the page is open.
func handle_input() -> void:
	if Input.is_action_just_pressed(&"ui_cancel") or Input.is_action_just_pressed(&"ui_left"):
		Sfx.play(&"ui_back")
		close()
		return
	var step := int(Input.is_action_just_pressed(&"ui_down") or Input.is_action_just_pressed(&"move_down")) \
		- int(Input.is_action_just_pressed(&"ui_up") or Input.is_action_just_pressed(&"move_up"))
	if step != 0 and not _rows.is_empty():
		index = wrapi(index + step, 0, _rows.size())
		Sfx.play(&"ui_move")
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.01, 0.05, 0.6))
	draw_rect(PANEL, Color(0.07, 0.06, 0.12))
	draw_rect(PANEL, GOLD.darkened(0.3), false, 1.0)
	draw_rect(Rect2(PANEL.position, Vector2(PANEL.size.x, 2)), GOLD)
	var at := PANEL.position + Vector2(12, 10)
	draw_string(DISPLAY_FONT, at + Vector2(0, 14), "SIDE QUESTS", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD)
	_text(at + Vector2(150, 12), "%d DONE   %d OPEN" % [Party.quests_done.size(), Party.quests_active.size()], Color.WHITE)
	var top := at.y + 30.0
	if _rows.is_empty():
		_text(Vector2(at.x, top + 12), "Nobody has asked for anything yet.", BODY)
		_text(Vector2(at.x, top + 26), "Look for a diamond over someone's head, and take the alleys.", DIM)
	var first := clampi(index - ROWS + 1, 0, maxi(_rows.size() - ROWS, 0))
	for i in range(first, mini(first + ROWS, _rows.size())):
		_draw_row(_rows[i], Vector2(at.x, top + (i - first) * ROW_H), i == index)
	if not _rows.is_empty():
		_draw_details(_rows[index], Vector2(at.x + 200, top), 256.0)
	_text(Vector2(at.x, PANEL.end.y - 6), "Up / Down  select      B / Esc  back", Color(0.45, 0.43, 0.55))


func _draw_row(row: Dictionary, at: Vector2, chosen: bool) -> void:
	if chosen:
		draw_rect(Rect2(at.x - 4, at.y, 188, ROW_H), Color(1, 1, 1, 0.16))
		draw_rect(Rect2(at.x - 4, at.y, 2, ROW_H), GOLD)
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
		name = "Ways in, %s" % row.place
		note = "open now" if not now.is_empty() else ("%d shut" % shut.size() if not shut.is_empty() else "all open")
		done = shut.is_empty()
	else:
		var n := Party.set_count(row.set, row.ward)
		name = row.set
		note = "%d / %d" % [n.x, n.y]
		done = n.x == n.y
	_text(at + Vector2(4, 10), name, Color(0.62, 0.85, 0.68) if done else Color.WHITE)
	var w := get_theme_default_font().get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	_text(at + Vector2(178 - w, 10), note, Color(0.6, 1.0, 0.7) if done else GOLD)


func _draw_details(row: Dictionary, at: Vector2, width: float) -> void:
	var y := at.y + 8.0
	if row.has("quest"):
		var quest: QuestData = row.quest
		var done := Party.quests_done.has(quest.id)
		_text(Vector2(at.x, y), quest.title, GOLD)
		_text(Vector2(at.x, y + 12), "%s  -  %s" % [quest.giver, quest.place], DIM)
		draw_rect(Rect2(at.x, y + 18, width, 1), Color(1, 1, 1, 0.12))
		y = _paragraph(quest.ending if done and quest.ending != "" else quest.summary, Vector2(at.x, y + 32), width) + 8.0
		for step in quest.steps:
			var p := Party.step_progress(step)
			var ok := done or p.x == p.y
			draw_rect(Rect2(at.x, y - 7, 7, 7), Color(0.6, 1.0, 0.7) if ok else DIM, ok)
			_text(Vector2(at.x + 13, y), step.text + ("  %d / %d" % [p.x, p.y] if p.y > 1 and not ok else ""), DIM if ok else BODY)
			y += 13.0
		if not done and Party.quest_ready(quest.id):
			_text(Vector2(at.x, y + 4), "Go back to %s." % quest.giver, GOLD)
	elif row.has("gates"):
		_text(Vector2(at.x, y), "Ways in", GOLD)
		_text(Vector2(at.x, y + 12), row.place, DIM)
		draw_rect(Rect2(at.x, y + 18, width, 1), Color(1, 1, 1, 0.12))
		y += 32.0
		for g: HeroGateData in row.gates:
			var open := Party.has_mark(HeroGateData.open_mark(g.id))
			var hero := HeroGateData.opener(g.needs)
			_text(Vector2(at.x, y), "%s  -  %s" % [g.title, g.place], DIM if open else Color.WHITE)
			y += 11.0
			if open:
				_text(Vector2(at.x, y), "Open.", Color(0.6, 1.0, 0.7))
				y += 15.0
				continue
			y = _paragraph(g.hint, Vector2(at.x, y), width)
			_text(Vector2(at.x, y), "%s can open this now." % hero.display_name if hero else "Nobody in the crew can open this yet.", hero.accent if hero else DIM)
			y += 16.0
	else:
		_text(Vector2(at.x, y), row.set, GOLD)
		_text(Vector2(at.x, y + 12), row.place, DIM)
		draw_rect(Rect2(at.x, y + 18, width, 1), Color(1, 1, 1, 0.12))
		y += 32.0
		for c: CollectableData in Party.collectables.values():
			if c.set_name != row.set or c.ward != row.ward or c.kind == CollectableData.Kind.MEMORY:
				continue
			var found := Party.has_mark(c.id)
			_text(Vector2(at.x, y), c.title if found else "?  ?  ?", c.color.lightened(0.2) if found else DIM)
			y = _paragraph(c.body, Vector2(at.x, y + 11), width) + 5.0 if found else y + 14.0


func _paragraph(text: String, at: Vector2, width: float) -> float:
	var font := get_theme_default_font()
	draw_multiline_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, width, 8, -1, BODY)
	return at.y + font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, 8).y


func _text(at: Vector2, text: String, color: Color) -> void:
	draw_string(get_theme_default_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, color)
