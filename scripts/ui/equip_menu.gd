extends Control
## Pause menu with the equip screen. Built for a controller first:
## d-pad / stick to move, A to choose, B to go back, Start to close,
## RB to switch which hero you're equipping. Keyboard: arrows, Enter, Esc, Tab.

signal opened
signal closed

const SLOTS: Array[StringName] = [&"weapon", &"body", &"head", &"acc1", &"acc2"]
const SLOT_NAMES := {&"weapon": "Weapon", &"body": "Body", &"head": "Head", &"acc1": "Accessory", &"acc2": "Accessory"}
const PANEL := Rect2(80, 40, 480, 270)
const ROW_H := 14.0

var is_open := false
var column := 0
var slot_index := 0
var item_index := 0
var _options: Array = []  # EquipmentData, or null for "remove"
var _labels: Array[Label] = []
var _label_count := 0
var _notice := ""
var _notice_time := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	Party.equipment_changed.connect(queue_redraw)
	Party.lead_changed.connect(func(_h: HeroData) -> void: _refresh_options())


func _process(delta: float) -> void:
	if _notice_time > 0.0:
		_notice_time -= delta
		queue_redraw()
	if not is_open:
		if Input.is_action_just_pressed(&"pause"):
			open()
		return
	if column == 1 and Input.is_action_just_pressed(&"ui_cancel"):
		Sfx.play(&"ui_back")
		column = 0
	elif Input.is_action_just_pressed(&"pause") or (column == 0 and Input.is_action_just_pressed(&"ui_cancel")):
		close()
		return
	elif Input.is_action_just_pressed(&"switch_hero"):
		if Party.cycle_lead():
			Sfx.play(&"hero_switch")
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


func _move(step: int) -> void:
	Sfx.play(&"ui_move")
	if column == 0:
		slot_index = wrapi(slot_index + step, 0, SLOTS.size())
	elif not _options.is_empty():
		item_index = wrapi(item_index + step, 0, _options.size())


func _pressed_up() -> bool:
	return Input.is_action_just_pressed(&"ui_up") or Input.is_action_just_pressed(&"move_up")


func _pressed_down() -> bool:
	return Input.is_action_just_pressed(&"ui_down") or Input.is_action_just_pressed(&"move_down")


func _hero_id() -> StringName:
	return Party.lead.id if Party.lead else &""


func _refresh_options() -> void:
	var slot := SLOTS[slot_index]
	_options = []
	for item in Party.options_for(_hero_id(), slot):
		_options.append(item)
	if slot != &"weapon":
		_options.append(null)
	item_index = clampi(item_index, 0, maxi(_options.size() - 1, 0))


## The item the cursor is on, for the description and stat preview.
func _highlighted() -> EquipmentData:
	if column == 1:
		return _options[item_index] if item_index < _options.size() else null
	return Party.equipped(_hero_id(), SLOTS[slot_index])


func _preview_stats() -> EquipStats:
	if column != 1:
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


func _draw() -> void:
	_label_count = 0
	if is_open:
		_draw_menu()
	for i in range(_label_count, _labels.size()):
		_labels[i].visible = false


func _draw_menu() -> void:
	var lead := Party.lead
	if lead == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.01, 0.05, 0.6))
	draw_rect(PANEL, Color(0.07, 0.06, 0.12, 0.96))
	draw_rect(PANEL, lead.accent.darkened(0.2), false, 1.0)
	draw_rect(Rect2(PANEL.position, Vector2(PANEL.size.x, 2)), lead.accent)
	var origin := PANEL.position + Vector2(12, 10)

	_text(origin, "EQUIPMENT", lead.accent, 16)
	_text(origin + Vector2(150, 6), "%s  LV %d" % [lead.display_name.to_upper(), Party.get_level(lead.id)], Color.WHITE)
	if Party.available().size() > 1:
		_text(origin + Vector2(330, 6), "RB / Tab  next hero", Color(0.6, 0.58, 0.7))

	# Slots.
	var top := origin.y + 30
	for i in SLOTS.size():
		var y := top + i * ROW_H * 1.6
		var item := Party.equipped(lead.id, SLOTS[i])
		var selected := i == slot_index
		if selected:
			draw_rect(Rect2(origin.x - 4, y - 2, 210, 20), Color(1, 1, 1, 0.08 if column == 1 else 0.16))
			draw_rect(Rect2(origin.x - 4, y - 2, 2, 20), lead.accent)
		_text(Vector2(origin.x + 4, y - 1), SLOT_NAMES[SLOTS[i]].to_upper(), Color(0.55, 0.53, 0.68))
		if item:
			draw_rect(Rect2(origin.x + 4, y + 10, 5, 5), item.icon_color)
			_text(Vector2(origin.x + 13, y + 7), item.display_name, Color.WHITE)
		else:
			_text(Vector2(origin.x + 13, y + 7), "-", Color(0.45, 0.43, 0.55))

	# Item list for the chosen slot.
	var list_x := origin.x + 230
	_text(Vector2(list_x, top - 12), "OWNED", Color(0.55, 0.53, 0.68))
	if column == 1:
		for i in _options.size():
			var item: EquipmentData = _options[i]
			var y := top + i * ROW_H
			if i == item_index:
				draw_rect(Rect2(list_x - 4, y - 1, 220, ROW_H), Color(1, 1, 1, 0.16))
				draw_rect(Rect2(list_x - 4, y - 1, 2, ROW_H), lead.accent)
			if item:
				draw_rect(Rect2(list_x + 2, y + 4, 5, 5), item.icon_color)
				var worn := Party.equipped(lead.id, SLOTS[slot_index]) == item
				_text(Vector2(list_x + 11, y + 1), item.display_name + ("  (on)" if worn else ""), Color.WHITE)
			else:
				_text(Vector2(list_x + 11, y + 1), "Remove", Color(0.6, 0.58, 0.7))
	else:
		var count := Party.options_for(lead.id, SLOTS[slot_index]).size()
		_text(Vector2(list_x, top), "%d item%s for this slot" % [count, "" if count == 1 else "s"], Color(0.6, 0.58, 0.7))
		_text(Vector2(list_x, top + ROW_H), "A / Enter  choose", Color(0.45, 0.43, 0.55))

	# Description and stats.
	var bottom := PANEL.end.y - 76
	draw_rect(Rect2(PANEL.position.x + 8, bottom - 6, PANEL.size.x - 16, 1), Color(1, 1, 1, 0.1))
	var shown := _highlighted()
	if shown:
		_text(Vector2(origin.x, bottom), shown.display_name, shown.icon_color.lightened(0.3))
		_text(Vector2(origin.x, bottom + 12), shown.description, Color(0.75, 0.73, 0.85))
		_text(Vector2(origin.x, bottom + 24), shown.stat_line(), Color(1, 0.85, 0.5))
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
