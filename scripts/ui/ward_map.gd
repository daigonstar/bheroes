class_name WardMap
extends CanvasLayer
## The map of the ward the hero is in, opened with M or Select. It fills in as
## places come on screen, and the game waits while it's open. Every stage adds
## one; what's on it comes from WardAtlas. (The bunker's map of the whole city is
## world_map.gd.)

signal opened
signal closed

const GROUP := &"ward_map"
const NEAR := 1.0 / 20.0
const FAR := 1.0 / 40.0
## Screen pixels a second.
const PAN_SPEED := 260.0
const VIEW := Rect2(0, 30, 640, 306)
const DISPLAY_FONT := preload("res://assets/fonts/BarlowCondensed-BoldItalic.ttf")
const GLYPH_DIR := "res://assets/ui/ui_glyphs/"
const AMBER := Color(1.0, 0.78, 0.45)
const PAPER := Color(0.93, 0.9, 0.98)
const DIM := Color(0.62, 0.6, 0.74)

var is_open := false
var zoom := NEAR
## The point of the map in the middle of the screen.
var looking_at := Vector2.ZERO

var _atlas: WardAtlas
## The pause menu, which would open on the same press that closes the map.
var _menu: Node
var _using_pad := false
var _time := 0.0
var _title := ""
var _marks: Array[Dictionary] = []
var _links: Array[PackedVector2Array] = []
var _zones: Array[Dictionary] = []
## What can be scrolled to: everything that's been seen.
var _edges := Rect2()
## Where names have gone this frame, so the next one moves out of the way.
var _names: Array[Rect2] = []
var _paper: Node2D
var _ground: Node2D
var _signs: Node2D
var _frame: Node2D
var _font: Font


func _init(atlas: WardAtlas, menu: Node) -> void:
	_atlas = atlas
	_menu = menu


func _ready() -> void:
	add_to_group(GROUP)
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var view := Control.new()
	view.position = VIEW.position
	view.size = VIEW.size
	view.clip_contents = true
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	_font = view.get_theme_default_font()
	_paper = _sheet(_draw_paper, view)
	# The places are drawn once and then only moved; the marks blink.
	_ground = _sheet(_draw_ground, view)
	_signs = _sheet(_draw_signs, view)
	_frame = _sheet(_draw_frame, self)


func _sheet(draw: Callable, parent: Node) -> Node2D:
	var c := Node2D.new()
	c.draw.connect(draw)
	parent.add_child(c)
	return c


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.45):
		_using_pad = true
	elif event is InputEventKey:
		_using_pad = false


func _process(delta: float) -> void:
	if not is_open:
		if Input.is_action_just_pressed(&"map") and not get_tree().paused and not _in_scene():
			open()
		return
	_time += delta
	# A and Y first: the player may have put the map itself on one of them.
	if Input.is_action_just_pressed(&"ui_accept"):
		set_zoom(FAR if zoom == NEAR else NEAR)
		Sfx.play(&"ui_move")
	elif Input.is_action_just_pressed(&"menu_extra"):
		Settings.minimap = not Settings.minimap
		Settings.save_settings()
		Sfx.play(&"ui_accept")
	elif Input.is_action_just_pressed(&"map") or Input.is_action_just_pressed(&"ui_cancel") or Input.is_action_just_pressed(&"pause"):
		close()
		return
	pan(Input.get_vector(&"ui_left", &"ui_right", &"ui_up", &"ui_down") * PAN_SPEED * delta)
	_paper.queue_redraw()
	_signs.queue_redraw()
	_frame.queue_redraw()


## Cutscenes and memories switch the pause menu off while they play. The map
## stays shut for them too.
func _in_scene() -> bool:
	return _menu != null and _menu.process_mode == Node.PROCESS_MODE_DISABLED


func open() -> void:
	if is_open:
		return
	is_open = true
	visible = true
	get_tree().paused = true
	if _menu:
		_menu.process_mode = Node.PROCESS_MODE_DISABLED
	_title = _atlas.ward_title().to_upper()
	_marks = _atlas.marks()
	_links = _atlas.links()
	_zones = _atlas.zone_names()
	_edges = Rect2(_atlas.hero_at(), Vector2.ZERO)
	for place in _atlas.places:
		for cell in place.seen:
			var box := place.cell_rect(cell)
			_edges = _edges.merge(Rect2(place.to_map(box.position), box.size))
	looking_at = _atlas.hero_at()
	set_zoom(NEAR)
	Sfx.play(&"menu_open")
	opened.emit()


func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	Sfx.play(&"menu_close")
	closed.emit()
	# B is also the dodge button: stay paused until the hero can't see the press.
	await get_tree().physics_frame
	await get_tree().process_frame
	if not is_open:
		get_tree().paused = false
		if _menu:
			_menu.process_mode = Node.PROCESS_MODE_ALWAYS


func set_zoom(to: float) -> void:
	zoom = to
	_ground.queue_redraw()
	pan(Vector2.ZERO)


## Moves the view by this many screen pixels, no further than what's been seen.
func pan(by: Vector2) -> void:
	looking_at = (looking_at + by / zoom).clamp(_edges.position, _edges.end)
	_ground.position = (VIEW.size / 2.0 - looking_at * zoom).round()
	_signs.position = _ground.position


## The place under the middle of the screen, or null.
func pointed_at() -> WardPlace:
	for place in _atlas.places:
		if place.visited() and Rect2(place.at, place.rect.size).has_point(looking_at):
			return place
	return null


# -------------------------------------------------------------------- drawing

## Dark, with a faint grid that moves with the map.
func _draw_paper() -> void:
	_paper.draw_rect(Rect2(Vector2.ZERO, VIEW.size), Color(0.035, 0.03, 0.075))
	var step := 32.0
	var from := _ground.position.posmod(step)
	for i in int(VIEW.size.x / step) + 1:
		_paper.draw_rect(Rect2(from.x + i * step, 0, 1, VIEW.size.y), Color(1, 1, 1, 0.03))
	for i in int(VIEW.size.y / step) + 1:
		_paper.draw_rect(Rect2(0, from.y + i * step, VIEW.size.x, 1), Color(1, 1, 1, 0.03))


func _draw_ground() -> void:
	for way in _links:
		_draw_link(way[0] * zoom, way[1] * zoom)
	for place in _atlas.places:
		if place.visited():
			MapArt.draw_place(_ground, place, zoom, Vector2.ZERO, place == _atlas.here)


## A dotted line from door to door: straight up or down, with a step across if
## the doors aren't lined up.
func _draw_link(from: Vector2, to: Vector2) -> void:
	var turn := roundf(to.y + (18.0 if from.y > to.y else -18.0))
	var points := PackedVector2Array([from, Vector2(from.x, turn), Vector2(to.x, turn), to])
	for i in 3:
		var a := points[i].round()
		var b := points[i + 1].round()
		var steps := int(a.distance_to(b) / 4.0)
		for n in steps + 1:
			_ground.draw_rect(Rect2((a + (b - a).normalized() * n * 4.0).round() - Vector2(0, 2), Vector2(2, 2)), Color(0.5, 0.48, 0.72))


func _draw_signs() -> void:
	_names.clear()
	var pointed := pointed_at()
	for place in _atlas.places:
		if place == _atlas.main or not place.visited() or (zoom == FAR and place != pointed and place != _atlas.here):
			continue
		_name_tag(_top_left(place), place.title, AMBER if place == _atlas.here else PAPER)
	if zoom == NEAR:
		for z in _zones:
			_name_tag(z.at * zoom, z.text, AMBER if _atlas.here == _atlas.main else PAPER)
	for m in _marks:
		MapArt.draw_mark(_signs, m.kind, m.at * zoom, m.color, _time)
	for m in _marks:  # over the marks, so they can be read
		if m.text != "" and (zoom == NEAR or m.kind == WardAtlas.Mark.HERO_QUEST):
			_name_tag(m.at * zoom + Vector2(7, 3), m.text, m.color.lightened(0.3))
	MapArt.draw_hero(_signs, _atlas.hero_at() * zoom, Party.lead.accent if Party.lead else Color.WHITE, _time)


## The corner of what's been seen of a place, for its name.
func _top_left(place: WardPlace) -> Vector2:
	var from := place.rect.end
	for cell in place.seen:
		from = from.min(place.cell_rect(cell).position)
	return place.to_map(from) * zoom


func _name_tag(at: Vector2, text: String, color: Color) -> void:
	text = text.to_upper()
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var box := Rect2(at + Vector2(1, -12), Vector2(width + 4.0, 9))
	while _names.any(func(other: Rect2) -> bool: return other.intersects(box)):
		box.position.y -= 9.0
	_names.append(box)
	_text(_signs, box.position + Vector2(0, 8), text, color)


func _text(on: Node2D, at: Vector2, text: String, color: Color) -> void:
	on.draw_string_outline(_font, at.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, MapArt.DARK)
	on.draw_string(_font, at.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, color)


func _draw_frame() -> void:
	for bar in [Rect2(0, 0, 640, VIEW.position.y), Rect2(0, VIEW.end.y, 640, 360 - VIEW.end.y)]:
		_frame.draw_rect(bar, Color(0.05, 0.04, 0.1))
		UiKit.nine(_frame, "ui_menu", "detail_panel", bar.grow(-1), 6)
	for y in [VIEW.position.y - 1.0, VIEW.end.y]:
		_frame.draw_rect(Rect2(0, y, 640, 1), Color(0.95, 0.54, 0.24, 0.8))
	_frame.draw_string(DISPLAY_FONT, Vector2(12, 21), _title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, AMBER)
	var n := _atlas.found()
	var note := "%d PLACE%s FOUND" % [n, "" if n == 1 else "S"]
	var w := _font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	_text(_frame, Vector2(628 - w, 18), note, PAPER)
	# What the marks mean, then the buttons.
	var x := 12.0
	for item: Array in [[WardAtlas.Mark.DOOR_NEW, "NOT BEEN IN", MapArt.NEW], [WardAtlas.Mark.DOOR_SHUT, "SHUT", MapArt.RED],
			[WardAtlas.Mark.EXIT, "OTHER WARD", Color(1.0, 0.72, 0.35)], [WardAtlas.Mark.QUEST, "SIDE QUEST", QuestLog.GOLD],
			[WardAtlas.Mark.FIND, "LEFT BEHIND", Color(0.55, 0.95, 1.0)], [WardAtlas.Mark.RELAY, "RELAY", Color(1.0, 0.6, 0.26)]]:
		MapArt.draw_mark(_frame, item[0], Vector2(x + 3, 353), item[2], 0.0)
		x = _legend_text(x + 11, item[1])
	x = 412.0
	for item: Array in [["pad_lstick", "WASD", "MOVE"], ["pad_a", "ENTER", "ZOOM"], ["pad_y", "R", "MINIMAP"], ["pad_b", "ESC", "BACK"]]:
		x = _key(x, item[0], item[1])
		x = _legend_text(x, item[2])


func _legend_text(x: float, text: String) -> float:
	var font := ThemeDB.fallback_font
	_frame.draw_string(font, Vector2(x, 352), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, DIM)
	return x + font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x + 8.0


## A button, for whichever was used last: the pad or the keyboard.
func _key(x: float, pad: String, key: String) -> float:
	var font := ThemeDB.fallback_font
	if _using_pad and ResourceLoader.exists(GLYPH_DIR + pad + ".png"):
		var art := load(GLYPH_DIR + pad + ".png") as Texture2D
		var w := 13.0 * art.get_width() / art.get_height()
		_frame.draw_texture_rect(art, Rect2(x, 342, w, 13), false)
		return x + w + 3.0
	var width := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x + 6.0
	_frame.draw_rect(Rect2(x, 343, width, 11), Color(0.2, 0.18, 0.3))
	_frame.draw_rect(Rect2(x, 343, width, 11), DIM, false, 1.0)
	_frame.draw_string(font, Vector2(x + 3, 352), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, PAPER)
	return x + width + 3.0
