extends Control
## Pause menu with the equip screen. Built for a controller first:
## d-pad / stick to move, A to choose, B to go back, Start to close,
## RB to switch which hero you're equipping. Keyboard: arrows, Enter, Esc, Tab.

signal opened
signal closed

## On: Tab / RB also changes who is leading. Off (the hub): it only changes
## whose gear you are looking at.
@export var changes_lead := true

const SLOTS: Array[StringName] = [&"weapon", &"body", &"head", &"acc1", &"acc2"]
const SLOT_NAMES := {&"weapon": "Weapon", &"body": "Body", &"head": "Head", &"acc1": "Accessory", &"acc2": "Accessory"}
const PAGE_NAMES := {&"lore": "WARD LORE", &"quests": "SIDE QUESTS", &"bunker": "BACK TO THE BUNKER", &"quit": "SAVE AND QUIT"}
const PAGE_COLORS := {&"lore": Color(0.35, 0.92, 1.0), &"quests": QuestLog.GOLD, &"bunker": Color(1, 0.78, 0.45), &"quit": Color(1.0, 0.52, 0.45)}
const PANEL := Rect2(80, 40, 480, 270)
const ROW_H := 14.0
const LORE_ROWS := 14
const TITLE_SCENE := "res://scenes/ui/title_screen.tscn"
const ICON_DIR := "res://assets/ui/ui_icons/"
const SHOP_UI_DIR := "res://assets/ui/ui_shop_save/"
const DISPLAY_FONT := preload("res://assets/fonts/BarlowCondensed-BoldItalic.ttf")

var is_open := false
var column := 0
var slot_index := 0
var item_index := 0
var lore_mode := false
var lore_index := 0
## The side quest page (scripts/ui/quest_log.gd), over this menu while it's open.
var quest_log: QuestLog
## Whose gear is shown.
var _shown: HeroData
var _options: Array = []  # EquipmentData, or null for "remove"
var _labels: Array[Label] = []
var _label_count := 0
var _notice := ""
var _notice_time := 0.0
var _icon_cache: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	quest_log = QuestLog.new()
	add_child(quest_log)
	quest_log.closed.connect(queue_redraw)
	Party.equipment_changed.connect(queue_redraw)
	Party.lead_changed.connect(func(_h: HeroData) -> void:
		_shown = Party.lead
		_refresh_options())


func _process(delta: float) -> void:
	if _notice_time > 0.0:
		_notice_time -= delta
		queue_redraw()
	if not is_open:
		if Input.is_action_just_pressed(&"pause"):
			open()
		return
	if quest_log.is_open:
		if Input.is_action_just_pressed(&"pause"):
			quest_log.close()
			close()
		else:
			quest_log.handle_input()
		return
	if lore_mode:
		if Input.is_action_just_pressed(&"pause"):
			close()
		elif Input.is_action_just_pressed(&"ui_cancel") or Input.is_action_just_pressed(&"ui_left"):
			Sfx.play(&"ui_back")
			lore_mode = false
		elif _pressed_up():
			var count := Party.lore_found.size()
			if count > 0:
				lore_index = wrapi(lore_index - 1, 0, count)
				Sfx.play(&"ui_move")
		elif _pressed_down():
			var count := Party.lore_found.size()
			if count > 0:
				lore_index = wrapi(lore_index + 1, 0, count)
				Sfx.play(&"ui_move")
		queue_redraw()
		return
	if column == 1 and Input.is_action_just_pressed(&"ui_cancel"):
		Sfx.play(&"ui_back")
		column = 0
	elif Input.is_action_just_pressed(&"pause") or (column == 0 and Input.is_action_just_pressed(&"ui_cancel")):
		close()
		return
	elif Input.is_action_just_pressed(&"switch_hero"):
		_next_hero()
		column = 0
	elif _pressed_up():
		_move(-1)
	elif _pressed_down():
		_move(1)
	elif Input.is_action_just_pressed(&"ui_accept") or (column == 0 and Input.is_action_just_pressed(&"ui_right")):
		_accept()
	elif column == 1 and Input.is_action_just_pressed(&"ui_left"):
		Sfx.play(&"ui_back")
		column = 0
	queue_redraw()


func open() -> void:
	is_open = true
	visible = true
	column = 0
	slot_index = mini(slot_index, SLOTS.size() + _pages().size() - 1)
	_shown = Party.lead
	lore_mode = false
	lore_index = clampi(lore_index, 0, maxi(Party.lore_found.size() - 1, 0))
	get_tree().paused = true
	_refresh_options()
	Sfx.play(&"menu_open")
	opened.emit()
	queue_redraw()


func close() -> void:
	is_open = false
	visible = false
	Sfx.play(&"menu_close")
	closed.emit()
	# B closes the menu and is also the dodge button. Stay paused until the
	# next physics tick is over, so the hero never sees the press that closed it.
	await get_tree().physics_frame
	await get_tree().process_frame
	if not is_open:
		get_tree().paused = false


## Choose a slot (column 0) or equip the highlighted item (column 1).
func _accept() -> void:
	if column == 0:
		match _page():
			&"lore":
				Sfx.play(&"ui_accept")
				lore_mode = true
				lore_index = clampi(lore_index, 0, maxi(Party.lore_found.size() - 1, 0))
				return
			&"quests":
				Sfx.play(&"ui_accept")
				quest_log.open()
				queue_redraw()
				return
			&"bunker":
				Sfx.play(&"ui_accept")
				go_to_bunker()
				return
			&"quit":
				Sfx.play(&"ui_accept")
				quit_to_title()
				return
		Sfx.play(&"ui_accept")
		_refresh_options()
		column = 1
		var current := Party.equipped(_hero_id(), SLOTS[slot_index])
		# Start on what's worn, or on the first item if the slot is empty.
		item_index = maxi(_options.find(current), 0) if current else 0
	else:
		var item: EquipmentData = _options[item_index] if item_index < _options.size() else null
		Party.equip(_hero_id(), SLOTS[slot_index], item.id if item else &"")
		Sfx.play(&"equip")
		_notice = ("Equipped " + item.display_name) if item else "Removed"
		_notice_time = 1.5
		column = 0


## Save and go back to the title screen. Continue starts from the last checkpoint.
func quit_to_title() -> void:
	if Saves.slot > 0 and not Saves.save_now():
		_notice = "Couldn't save"
		_notice_time = 4.0
		return
	Saves.slot = 0  # saved already
	is_open = false
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file(TITLE_SCENE)


## Leave a ward that's open to walk around in. The hub saves on arrival.
func go_to_bunker() -> void:
	is_open = false
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file(Saves.HUB_SCENE)


## The rows under the equipment slots.
func _pages() -> Array[StringName]:
	var level := get_tree().current_scene as CinderWardLevel
	if level and level.can_leave():
		return [&"lore", &"quests", &"bunker", &"quit"]
	return [&"lore", &"quests", &"quit"]


## The row the cursor is on, or &"" on an equipment slot.
func _page() -> StringName:
	var i := slot_index - SLOTS.size()
	return _pages()[i] if i >= 0 and i < _pages().size() else &""


func _move(step: int) -> void:
	Sfx.play(&"ui_move")
	if column == 0:
		slot_index = wrapi(slot_index + step, 0, SLOTS.size() + _pages().size())
	elif not _options.is_empty():
		item_index = wrapi(item_index + step, 0, _options.size())


func _pressed_up() -> bool:
	return Input.is_action_just_pressed(&"ui_up") or Input.is_action_just_pressed(&"move_up")


func _pressed_down() -> bool:
	return Input.is_action_just_pressed(&"ui_down") or Input.is_action_just_pressed(&"move_down")


func _next_hero() -> void:
	if changes_lead:
		if Party.cycle_lead():
			Sfx.play(&"hero_switch")
		return
	var heroes := Party.available()
	if heroes.size() > 1:
		_shown = heroes[(heroes.find(_shown) + 1) % heroes.size()]
		Sfx.play(&"ui_move")
		_refresh_options()


func _hero_id() -> StringName:
	return _shown.id if _shown else &""


func _refresh_options() -> void:
	if slot_index >= SLOTS.size():
		_options = []
		return
	var slot := SLOTS[slot_index]
	_options = []
	for item in Party.options_for(_hero_id(), slot):
		_options.append(item)
	if slot != &"weapon":
		_options.append(null)
	item_index = clampi(item_index, 0, maxi(_options.size() - 1, 0))


## The item the cursor is on, for the description and stat preview.
func _highlighted() -> EquipmentData:
	if slot_index >= SLOTS.size():
		return null
	if column == 1:
		return _options[item_index] if item_index < _options.size() else null
	return Party.equipped(_hero_id(), SLOTS[slot_index])


func _preview_stats() -> EquipStats:
	if column != 1 or slot_index >= SLOTS.size():
		return null
	var hero_id := _hero_id()
	var slot := SLOTS[slot_index]
	var stats := Party.growth_for(hero_id)
	var candidate := _highlighted()
	stats.add(candidate if slot == &"weapon" else Party.equipped(hero_id, &"weapon"))
	for s in Party.SHARED_SLOTS:
		var item := candidate if s == slot else Party.equipped(hero_id, s)
		if s != slot and candidate and item == candidate:
			item = null
		stats.add(item)
	return stats


# --- Drawing ------------------------------------------------------------

func _item_icon(item_id: StringName) -> Texture2D:
	var key := String(item_id)
	if not _icon_cache.has(key):
		var path := ICON_DIR + key + ".png"
		_icon_cache[key] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _icon_cache[key]


func _text(pos: Vector2, text: String, color := Color(0.85, 0.83, 0.95), size := 8) -> void:
	var label: Label
	if _label_count < _labels.size():
		label = _labels[_label_count]
	else:
		label = Label.new()
		label.add_theme_color_override(&"font_outline_color", Color(0.03, 0.02, 0.06))
		label.add_theme_constant_override(&"outline_size", 2)
		add_child(label)
		_labels.append(label)
	_label_count += 1
	label.visible = true
	label.position = pos
	label.text = text
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_font_size_override(&"font_size", size)
	if size >= 16:
		label.add_theme_font_override(&"font", DISPLAY_FONT)
	else:
		label.remove_theme_font_override(&"font")


func _draw() -> void:
	_label_count = 0
	if is_open and not quest_log.is_open:  # its page covers this one
		_draw_menu()
	for i in range(_label_count, _labels.size()):
		_labels[i].visible = false


func _draw_menu() -> void:
	var lead := _shown
	if lead == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.01, 0.05, 0.6))
	draw_rect(PANEL, Color(0.07, 0.06, 0.12, 0.96))
	draw_rect(PANEL, lead.accent.darkened(0.2), false, 1.0)
	draw_rect(Rect2(PANEL.position, Vector2(PANEL.size.x, 2)), lead.accent)
	var origin := PANEL.position + Vector2(12, 10)
	if lore_mode:
		_draw_lore_menu(origin, lead)
		return

	_text(origin, "EQUIPMENT", lead.accent, 16)
	_text(origin + Vector2(150, 6), "%s  LV %d" % [lead.display_name.to_upper(), Party.get_level(lead.id)], Color.WHITE)
	var wallet_rect := Rect2(PANEL.end.x - 164, PANEL.position.y + 5, 156, 31)
	draw_rect(wallet_rect, Color(0.035, 0.025, 0.075, 0.98))
	draw_rect(wallet_rect, Color(0.95, 0.58, 0.28), false, 1.0)
	draw_rect(Rect2(wallet_rect.position + Vector2(1, 1), Vector2(3, wallet_rect.size.y - 2)), Color(0.25, 0.88, 0.95))
	var coin_center := wallet_rect.position + Vector2(17, 15)
	draw_circle(coin_center, 9, Color(0.47, 0.29, 0.13))
	draw_circle(coin_center, 6, Color(1, 0.72, 0.28))
	draw_circle(coin_center, 3, Color(0.73, 0.43, 0.16))
	_text(wallet_rect.position + Vector2(33, 4), "%d CREDITS" % Party.credits, Color(1, 0.82, 0.45))
	if Party.available().size() > 1:
		_text(wallet_rect.position + Vector2(33, 16), "TAB / RB  NEXT HERO", Color(0.62, 0.64, 0.74))

	# Slots.
	var top := origin.y + 30
	for i in SLOTS.size():
		var y := top + i * ROW_H * 1.4
		var item := Party.equipped(lead.id, SLOTS[i])
		var selected := i == slot_index
		if selected:
			draw_rect(Rect2(origin.x - 4, y - 2, 210, 20), Color(1, 1, 1, 0.08 if column == 1 else 0.16))
			draw_rect(Rect2(origin.x - 4, y - 2, 2, 20), lead.accent)
		_text(Vector2(origin.x + 24, y - 1), SLOT_NAMES[SLOTS[i]].to_upper(), Color(0.55, 0.53, 0.68))
		if item:
			var icon := _item_icon(item.id)
			if icon:
				draw_texture_rect(icon, Rect2(origin.x + 2, y, 18, 18), false)
			else:
				draw_rect(Rect2(origin.x + 6, y + 6, 8, 8), item.icon_color)
			_text(Vector2(origin.x + 24, y + 7), item.display_name, Color.WHITE)
		else:
			var slot_icon: String = ["slot_weapon", "slot_body", "slot_head", "slot_accessory", "slot_accessory"][i]
			var empty_icon := _item_icon(StringName(slot_icon))
			if empty_icon:
				draw_texture_rect(empty_icon, Rect2(origin.x + 2, y, 18, 18), false, Color(1, 1, 1, 0.58))
			_text(Vector2(origin.x + 24, y + 7), "-", Color(0.45, 0.43, 0.55))

	# The other pages, one line each.
	var page_y := top + SLOTS.size() * ROW_H * 1.4
	for page in _pages():
		var color: Color = PAGE_COLORS[page]
		if page == _page():
			draw_rect(Rect2(origin.x - 4, page_y - 2, 210, 12), Color(1, 1, 1, 0.16))
			draw_rect(Rect2(origin.x - 4, page_y - 2, 2, 12), color)
		_text(Vector2(origin.x + 4, page_y - 1), PAGE_NAMES[page], color)
		if page == &"lore":
			_text(Vector2(origin.x + 100, page_y - 1), "%d / %d found" % [Party.lore_found.size(), Party.lore_items.size()], Color.WHITE)
		elif page == &"quests":
			_text(Vector2(origin.x + 100, page_y - 1), "%d done, %d open" % [Party.quests_done.size(), Party.quests_active.size()], Color.WHITE)
		page_y += 12.0

	# Item list for the chosen slot.
	var list_x := origin.x + 230
	_text(Vector2(list_x, top - 12), "OWNED", Color(0.55, 0.53, 0.68))
	if _page() == &"quests":
		_text(Vector2(list_x, top), "Side quests and collectables", Color(0.6, 0.58, 0.7))
		_text(Vector2(list_x, top + ROW_H), "A / Enter  open", Color(0.45, 0.43, 0.55))
	elif _page() == &"bunker":
		_text(Vector2(list_x, top), "Leave the ward and go home", Color(0.6, 0.58, 0.7))
		_text(Vector2(list_x, top + ROW_H), "Come back any time from the city map", Color(0.6, 0.58, 0.7))
		_text(Vector2(list_x, top + ROW_H * 2.0), "A / Enter  go", Color(0.45, 0.43, 0.55))
	elif _page() == &"quit":
		_text(Vector2(list_x, top), "Back to the title screen", Color(0.6, 0.58, 0.7))
		_text(Vector2(list_x, top + ROW_H), "Continue starts at your last checkpoint", Color(0.6, 0.58, 0.7))
		_text(Vector2(list_x, top + ROW_H * 2.0), "A / Enter  save and quit", Color(0.45, 0.43, 0.55))
	elif slot_index >= SLOTS.size():
		_text(Vector2(list_x, top), "Read notes, logs and plaques", Color(0.6, 0.58, 0.7))
		_text(Vector2(list_x, top + ROW_H), "A / Enter  open archive", Color(0.45, 0.43, 0.55))
	elif column == 1:
		for i in _options.size():
			var item: EquipmentData = _options[i]
			var y := top + i * ROW_H
			if i == item_index:
				draw_rect(Rect2(list_x - 4, y - 1, 220, ROW_H), Color(1, 1, 1, 0.16))
				draw_rect(Rect2(list_x - 4, y - 1, 2, ROW_H), lead.accent)
			if item:
				var icon := _item_icon(item.id)
				if icon:
					draw_texture_rect(icon, Rect2(list_x, y, 16, 14), false)
				else:
					draw_rect(Rect2(list_x + 2, y + 4, 5, 5), item.icon_color)
				var worn := Party.equipped(lead.id, SLOTS[slot_index]) == item
				_text(Vector2(list_x + 20, y + 1), item.display_name + ("  (on)" if worn else ""), Color.WHITE)
			else:
				var remove_icon := _item_icon(&"slot_locked")
				if remove_icon:
					draw_texture_rect(remove_icon, Rect2(list_x, y, 16, 14), false, Color(1, 1, 1, 0.45))
				_text(Vector2(list_x + 20, y + 1), "Remove", Color(0.6, 0.58, 0.7))
	else:
		var count := Party.options_for(lead.id, SLOTS[slot_index]).size()
		_text(Vector2(list_x, top), "%d item%s for this slot" % [count, "" if count == 1 else "s"], Color(0.6, 0.58, 0.7))
		_text(Vector2(list_x, top + ROW_H), "A / Enter  choose", Color(0.45, 0.43, 0.55))

	# Description and stats.
	var bottom := PANEL.end.y - 76
	draw_rect(Rect2(PANEL.position.x + 8, bottom - 6, PANEL.size.x - 16, 1), Color(1, 1, 1, 0.1))
	var shown := _highlighted()
	if shown:
		var shown_icon := _item_icon(shown.id)
		if shown_icon:
			draw_texture_rect(shown_icon, Rect2(origin.x, bottom - 4, 24, 24), false)
		_text(Vector2(origin.x + (28 if shown_icon else 0), bottom), shown.display_name, shown.icon_color.lightened(0.3))
		_text(Vector2(origin.x + 230, bottom), shown.stat_line(), Color(1, 0.85, 0.5))
		# Long descriptions wrap onto a second line inside the panel.
		var font := get_theme_default_font()
		var line := ""
		var line_y := bottom + 14
		for word in shown.description.split(" "):
			var longer := word if line == "" else line + " " + word
			if font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x > PANEL.size.x - 24:
				_text(Vector2(origin.x, line_y), line, Color(0.75, 0.73, 0.85))
				line_y += 11
				longer = word
			line = longer
		_text(Vector2(origin.x, line_y), line, Color(0.75, 0.73, 0.85))
	var now := Party.stats_for(lead.id)
	var preview := _preview_stats()
	var rows := [
		["ATK", now.attack, preview.attack if preview else now.attack],
		["DEF", now.defense, preview.defense if preview else now.defense],
		["MAX HP", lead.max_hp + now.max_hp, lead.max_hp + (preview.max_hp if preview else now.max_hp)],
		["DRAIN %", roundi(now.lifesteal * 100), roundi((preview.lifesteal if preview else now.lifesteal) * 100)],
	]
	for i in rows.size():
		var x := origin.x + i * 110
		var y := bottom + 40
		var before: int = rows[i][1]
		var after: int = rows[i][2]
		_text(Vector2(x, y), rows[i][0], Color(0.55, 0.53, 0.68))
		var color := Color.WHITE
		var text := str(before)
		if after != before:
			color = Color(0.5, 1, 0.6) if after > before else Color(1, 0.45, 0.45)
			text = "%d > %d" % [before, after]
		_text(Vector2(x + 44, y), text, color)
	var hint := "A / Enter  equip      B / Esc  back" if column == 1 else "A / Enter  choose slot      B / Esc  close"
	_text(Vector2(origin.x, PANEL.end.y - 14), hint, Color(0.45, 0.43, 0.55))
	if _notice_time > 0.0:
		_text(Vector2(origin.x + 300, PANEL.end.y - 14), _notice, Color(0.5, 1, 0.6, clampf(_notice_time, 0.0, 1.0)))


## The list shows LORE_ROWS entries and scrolls to keep the chosen one in view.
func lore_first_row(count: int) -> int:
	return clampi(lore_index - LORE_ROWS / 2, 0, maxi(count - LORE_ROWS, 0))


func _draw_lore_menu(origin: Vector2, lead: HeroData) -> void:
	_text(origin, "WARD LORE", Color(0.35, 0.92, 1.0), 16)
	_text(origin + Vector2(150, 6), "%d / %d ARCHIVED" % [Party.lore_found.size(), Party.lore_items.size()], Color.WHITE)
	var entries := Party.found_lore_entries()
	var top := origin.y + 30
	if entries.is_empty():
		_text(Vector2(origin.x, top + 10), "No ward records found yet.", Color(0.6, 0.58, 0.7))
		_text(Vector2(origin.x, top + 24), "Press Up at glowing terminals, plaques and doors.", Color(0.45, 0.43, 0.55))
	else:
		var first := lore_first_row(entries.size())
		for i in range(first, mini(first + LORE_ROWS, entries.size())):
			var e := entries[i]
			var y := top + (i - first) * ROW_H
			if i == lore_index:
				draw_rect(Rect2(origin.x - 4, y - 1, 185, ROW_H), Color(1, 1, 1, 0.16))
				draw_rect(Rect2(origin.x - 4, y - 1, 2, ROW_H), e.accent)
			_text(Vector2(origin.x + 4, y + 1), e.title, Color.WHITE if i == lore_index else Color(0.7, 0.68, 0.8))
		if entries.size() > LORE_ROWS:
			var track := LORE_ROWS * ROW_H
			draw_rect(Rect2(origin.x + 184, top - 1, 2, track), Color(1, 1, 1, 0.12))
			draw_rect(Rect2(origin.x + 184, top - 1 + track * first / entries.size(), 2, track * LORE_ROWS / entries.size()), Color(0.35, 0.92, 1.0))
		var cur := entries[clampi(lore_index, 0, entries.size() - 1)]
		var rx := origin.x + 200
		_text(Vector2(rx, top - 2), cur.title, cur.accent.lightened(0.25))
		_text(Vector2(rx, top + 10), "%s  -  %s" % [cur.category.to_upper(), cur.location], Color(0.55, 0.53, 0.68))
		draw_rect(Rect2(rx, top + 22, 256, 1), Color(1, 1, 1, 0.12))
		# Wrap body text manually at ~36 chars for crisp 640x360 pixel layout
		var words := cur.body.split(" ")
		var line := ""
		var ly := top + 30
		for w in words:
			if line.length() + w.length() + 1 > 38:
				_text(Vector2(rx, ly), line, Color(0.86, 0.84, 0.94))
				ly += 11
				line = w
			else:
				line = w if line.is_empty() else (line + " " + w)
		if not line.is_empty():
			_text(Vector2(rx, ly), line, Color(0.86, 0.84, 0.94))
	_text(Vector2(origin.x, PANEL.end.y - 14), "Up / Down  select      B / Esc  back", Color(0.45, 0.43, 0.55))
