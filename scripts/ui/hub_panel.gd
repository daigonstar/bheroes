class_name HubPanel
extends Control
## The hub's pop-up: a talk box along the bottom, or a list to pick from (the
## shop). The game is paused while it's open.
## Up / down to move, A or Enter to choose, B or Esc to leave.

signal closed
## A page of talk has come up, and this is whose it is ("" for nobody's).
signal page_turned(who: String)

const BOX := Rect2(60, 262, 520, 74)
const LIST := Rect2(120, 56, 400, 226)
const ROW_H := 26.0
const VISIBLE_ROWS := 5
## Where the words start in the talk box, past the face socket.
const TALK_X := 66.0
## What three lines of the talk box can hold.
const PAGE_CHARS := 170
const AMBER := Color(1, 0.78, 0.45)
const PAPER := Color(0.93, 0.9, 0.98)
const DIM := Color(0.6, 0.56, 0.7)

var is_open := false
var cursor := 0
var tab := 0
## Each row: {text, note, right, icon, enabled, action (Callable)}
var rows: Array[Dictionary] = []

var _pages: PackedStringArray = []
var _page := 0
var _shown := 0.0
var _title := ""
var _heading := ""
var _header := ""
var _notice := ""
var _show_wallet := true
var _tabs: Array[String] = []
var _make_rows: Callable
var _then: Callable
var _wait := 0.0
## Icons drawn so far. Kept here because a texture nobody holds is freed
## before the frame is shown, and comes out as a white square.
var _icons := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## Cuts a long text into pages that fit the talk box, between sentences.
static func split_pages(text: String) -> PackedStringArray:
	var pages: PackedStringArray = []
	var page := ""
	for part in text.replace("\n", " ").replace(". ", ".\n").replace("? ", "?\n").split("\n", false):
		if page != "" and page.length() + part.length() + 1 > PAGE_CHARS:
			pages.append(page)
			page = part
		else:
			page = part if page == "" else page + " " + part
	if page != "":
		pages.append(page)
	return pages


## Shows pages of talk, then runs `then` (if given) or closes. With a heading
## (something you're reading), every page gets it instead of a speaker's name.
func talk(pages: PackedStringArray, then := Callable(), heading := "") -> void:
	_heading = heading
	_open()
	rows = []
	_pages = pages  # names go in when shown, because the face is found by the written one
	_page = 0
	_shown = 0.0
	_then = then
	if not _pages.is_empty():
		page_turned.emit(_speaker())


## Shows a list. make_rows() is asked again after each choice, so prices and
## counts stay right. Pass `tabs` for a tabbed list (make_rows receives `tab`).
func pick(title: String, make_rows: Callable, show_wallet := true, tabs: Array[String] = [], header := "") -> void:
	_open()
	_pages = []
	_title = title
	_header = Party.with_names(header)
	_notice = ""
	_show_wallet = show_wallet
	_tabs = tabs
	tab = 0
	_make_rows = make_rows
	_refresh_rows()
	cursor = 0


## A Yes / No confirmation panel with a wrapped prompt above the two choices.
func confirm(title: String, body: String, yes_label: String, no_label: String, on_yes: Callable, on_no := Callable()) -> void:
	pick(title, func() -> Array[Dictionary]:
		return [
			{"text": yes_label, "note": "", "action": func() -> void:
				on_yes.call()},
			{"text": no_label, "note": "", "action": func() -> void:
				if on_no.is_valid():
					on_no.call()
				else:
					close()},
		], false, [], body)


func _refresh_rows() -> void:
	if not _make_rows.is_valid():
		rows = []
		return
	var next: Array = _make_rows.call(tab) if not _tabs.is_empty() else _make_rows.call()
	rows.assign(next)
	cursor = clampi(cursor, 0, maxi(rows.size() - 1, 0))


func notice(text: String) -> void:
	_notice = text


func _open() -> void:
	is_open = true
	visible = true
	_wait = 0.15
	get_tree().paused = true
	Sfx.play(&"menu_open")
	queue_redraw()


## Unpauses a moment later, so the button that closed this isn't also a jump.
func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	Sfx.play(&"menu_close")
	await get_tree().create_timer(0.1).timeout
	if not is_open:
		get_tree().paused = false
		closed.emit()


func _process(delta: float) -> void:
	if not is_open:
		return
	queue_redraw()
	_shown += delta * 60.0
	_wait -= delta
	if _wait > 0.0:
		return
	if Input.is_action_just_pressed(&"ui_cancel"):
		close()
	elif Input.is_action_just_pressed(&"ui_accept"):
		accept()
	elif _pages.is_empty() and not _tabs.is_empty() and (Input.is_action_just_pressed(&"ui_right") or Input.is_action_just_pressed(&"menu_tab_next")):
		_switch_tab(1)
	elif _pages.is_empty() and not _tabs.is_empty() and (Input.is_action_just_pressed(&"ui_left") or Input.is_action_just_pressed(&"menu_tab_prev")):
		_switch_tab(-1)
	elif not rows.is_empty() and Input.is_action_just_pressed(&"ui_down"):
		_move(1)
	elif not rows.is_empty() and Input.is_action_just_pressed(&"ui_up"):
		_move(-1)


func _switch_tab(step: int) -> void:
	tab = posmod(tab + step, _tabs.size())
	cursor = 0
	_notice = ""
	_refresh_rows()
	Sfx.play(&"ui_move")


func _move(step: int) -> void:
	cursor = posmod(cursor + step, rows.size())
	_notice = ""
	Sfx.play(&"ui_move")


func accept() -> void:
	if not _pages.is_empty():
		if _shown < _text().length():
			_shown = _text().length()
		elif _page < _pages.size() - 1:
			_page += 1
			_shown = 0.0
			page_turned.emit(_speaker())
			Sfx.play(&"ui_move")
		elif _then.is_valid():
			_then.call()
		else:
			close()
		return
	if rows.is_empty():
		close()
		return
	var row := rows[cursor]
	if not row.get("enabled", true):
		Sfx.play(&"ui_back")
		_notice = row.get("why", "")
		return
	Sfx.play(&"ui_accept")
	var prev_make := _make_rows
	var prev_tabs := _tabs
	var prev_title := _title
	(row["action"] as Callable).call()
	if is_open and _pages.is_empty() and _make_rows == prev_make and _tabs == prev_tabs and _title == prev_title and _make_rows.is_valid():
		_refresh_rows()


## "Sakura: Hello" is split into who and what.
func _speaker() -> String:
	if _heading != "":
		return _heading
	var at := _pages[_page].find(": ")
	return _pages[_page].left(at) if at > 0 and at < 24 else ""


func _text() -> String:
	var who := _speaker()
	return Party.with_names(_pages[_page].substr(who.length() + 2) if who != "" and _heading == "" else _pages[_page])


func _draw() -> void:
	if not is_open:
		return
	if not _pages.is_empty():
		_draw_talk()
	else:
		_draw_list()


func _frame(r: Rect2, talk := false) -> void:
	if talk and UiKit.nine_edges(self, "ui_dialogue", "dialogue_box", r.grow(6), 66, 14, 14, 14):
		return
	if not talk and UiKit.nine(self, "ui_menu", "menu_frame", r.grow(8), 16):
		return
	draw_rect(r, Color(0.045, 0.035, 0.075, 0.95))
	draw_rect(r, Color(0.36, 0.27, 0.3), false, 1.0)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), AMBER)


func _say(at: Vector2, text: String, c: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, font_size := 8) -> void:
	draw_string(get_theme_default_font(), at, text, align, width, font_size, c)


func _draw_talk() -> void:
	_frame(BOX, true)
	var who := _speaker()
	if who != "":
		var shown := Party.with_names(who)
		var tag := Rect2(BOX.position + Vector2(TALK_X - 4, 2), Vector2(get_theme_default_font().get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 10, 14))
		UiKit.fill(self, "ui_dialogue", "name_plate", tag)
		_say(BOX.position + Vector2(TALK_X, 13), shown, PAPER)
		# The speaker's face goes centred in the box's left socket.
		var socket := Rect2(BOX.position + Vector2(5, (BOX.size.y - 36.0) * 0.5), Vector2(36, 36))
		StoryCaption.draw_face(self, who.to_upper(), socket)
	draw_multiline_string(get_theme_default_font(), BOX.position + Vector2(TALK_X, 32), _text().left(int(_shown)),
		HORIZONTAL_ALIGNMENT_LEFT, BOX.size.x - TALK_X - 12, 8, 3, PAPER)
	if _shown >= _text().length():
		_say(BOX.position + Vector2(12, 68), "A / ENTER", DIM, HORIZONTAL_ALIGNMENT_RIGHT, BOX.size.x - 24)


func _draw_list() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.01, 0.04, 0.45))
	_frame(LIST)
	var title_w := LIST.size.x - (136.0 if _show_wallet else 28.0)
	_say(LIST.position + Vector2(14, 24), _title, AMBER, HORIZONTAL_ALIGNMENT_LEFT, title_w, 16)
	# What you can spend, on the wallet plate from the shop sheet.
	if _show_wallet:
		var wallet := Rect2(LIST.end.x - 118, LIST.position.y + 4, 110, 22)
		if UiKit.fill(self, "ui_shop_save", "wallet_plate", wallet):
			UiKit.at(self, "ui_hud", "credit_icon", wallet.position + Vector2(8, 5))
			_say(wallet.position + Vector2(0, 15), str(Party.credits), AMBER, HORIZONTAL_ALIGNMENT_RIGHT, wallet.size.x - 10)
	var row_top := 34.0
	if not _tabs.is_empty():
		var tab_w := (LIST.size.x - 20.0) / float(_tabs.size())
		for i in _tabs.size():
			var tr := Rect2(LIST.position + Vector2(10.0 + i * tab_w, 32.0), Vector2(tab_w - 4.0, 16.0))
			var active := i == tab
			var plated := UiKit.fill(self, "ui_menu", "subtab_on" if active else "subtab_off", tr)
			if not plated:
				draw_rect(tr, Color(AMBER, 0.22 if active else 0.06))
				draw_rect(tr, AMBER if active else DIM, false, 1.0)
			var ink := MenuPage.ON_TAB_TEXT if (active and plated) else (Color.WHITE if active else DIM)
			_say(tr.position + Vector2(0, 11), _tabs[i], ink, HORIZONTAL_ALIGNMENT_CENTER, tr.size.x)
		row_top = 54.0
	if _header != "":
		var font := get_theme_default_font()
		var hw := LIST.size.x - 28.0
		draw_multiline_string(font, LIST.position + Vector2(14, row_top + 10), _header, HORIZONTAL_ALIGNMENT_LEFT, hw, 8, 5, PAPER)
		row_top += font.get_multiline_string_size(_header, HORIZONTAL_ALIGNMENT_LEFT, hw, 8).y + 14.0
	if rows.is_empty():
		_say(LIST.position + Vector2(16, row_top + 16), "Nothing here right now.", DIM)
	for i in mini(rows.size(), VISIBLE_ROWS):
		var idx := _first_row() + i
		var row := rows[idx]
		var r := Rect2(LIST.position + Vector2(10, row_top + i * ROW_H), Vector2(LIST.size.x - 20, ROW_H - 2))
		var on: bool = row.get("enabled", true)
		if idx == cursor:
			if not UiKit.nine(self, "ui_menu", "row_highlight", r, 3):
				draw_rect(r, Color(1, 0.55, 0.2, 0.18))
				draw_rect(r, Color(AMBER, 0.7), false, 1.0)
		var x := 8.0
		var icon := _icon(row.get("icon", &""))
		if icon:
			draw_texture(icon, r.position + Vector2(10, 0), Color.WHITE if on else Color(0.5, 0.5, 0.5))
			x = 40.0
		x += 6.0 if icon == null else 0.0
		var right_str: String = row.get("right", "")
		var right_w := get_theme_default_font().get_string_size(right_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x if right_str != "" else 0.0
		var text_w := maxf(r.size.x - x - right_w - (16.0 if right_str != "" else 10.0), 40.0)
		_say(r.position + Vector2(x, 10), row["text"], PAPER if on else DIM, HORIZONTAL_ALIGNMENT_LEFT, text_w)
		_say(r.position + Vector2(x, 20), row.get("note", ""), DIM, HORIZONTAL_ALIGNMENT_LEFT, text_w)
		_say(r.position + Vector2(0, 14), right_str, AMBER if on else DIM, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 8)
	if rows.size() > VISIBLE_ROWS:
		var first := _first_row()
		var bar_x := LIST.end.x - 8.0
		if first > 0:
			_say(Vector2(bar_x, LIST.position.y + row_top + 6), "^", DIM)
		if first + VISIBLE_ROWS < rows.size():
			_say(Vector2(bar_x, LIST.position.y + row_top + VISIBLE_ROWS * ROW_H - 6), "v", DIM)
	var foot := LIST.position + Vector2(14, LIST.size.y - 10)
	var hint := "LEFT/RIGHT tab   A choose   B back" if not _tabs.is_empty() else "A / ENTER choose   B / ESC leave"
	var hint_w := get_theme_default_font().get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	# Beside the hint if there's room, or else on a line of its own over it.
	var notice_w := get_theme_default_font().get_string_size(_notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var above := notice_w > LIST.size.x - 28.0 - hint_w - 8.0
	_say(foot - Vector2(0, 13.0 if above else 0.0), _notice, AMBER, HORIZONTAL_ALIGNMENT_LEFT, LIST.size.x - 28.0)
	_say(foot, hint, DIM, HORIZONTAL_ALIGNMENT_RIGHT, LIST.size.x - 28)


func _first_row() -> int:
	if rows.size() <= VISIBLE_ROWS:
		return 0
	return clampi(cursor - VISIBLE_ROWS / 2, 0, rows.size() - VISIBLE_ROWS)


func _icon(id: StringName) -> Texture2D:
	if id == &"":
		return null
	if not _icons.has(id):
		_icons[id] = MenuPage.icon_art(String(id))
	return _icons[id]
