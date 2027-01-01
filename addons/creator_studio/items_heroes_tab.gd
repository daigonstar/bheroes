@tool
extends VBoxContainer
## Balance editor for Equipment, Consumables and Heroes (stats & moves).

enum Mode { EQUIPMENT, CONSUMABLES, HEROES }

const COLOR_OK := Color(0.45, 0.85, 0.55)
const COLOR_WARN := Color(1.0, 0.5, 0.35)
const COLOR_MUTED := Color(0.68, 0.68, 0.74)

var _mode := Mode.EQUIPMENT
var _entries: Array[Dictionary] = []
var _filtered: Array[Dictionary] = []
var _current: Dictionary = {}

var _mode_btns: Array[Button] = []
var _search_edit: LineEdit
var _dup_btn: Button
var _list: ItemList
var _form_box: VBoxContainer
var _status_lbl: Label
var _dup_dialog: ConfirmationDialog
var _dup_name_edit: LineEdit


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build_ui()


func refresh() -> void:
	match _mode:
		Mode.EQUIPMENT:
			_entries = StudioData.list_items()
		Mode.CONSUMABLES:
			_entries = StudioData.list_consumables()
		Mode.HEROES:
			_entries = StudioData.list_heroes()
	_apply_filter()


func _build_ui() -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 6)
	add_child(bar)

	var labels := ["Equipment", "Consumables", "Heroes"]
	for i in labels.size():
		var b := Button.new()
		b.text = labels[i]
		b.toggle_mode = true
		b.button_pressed = i == 0
		b.pressed.connect(_set_mode.bind(i))
		bar.add_child(b)
		_mode_btns.append(b)

	_search_edit = LineEdit.new()
	_search_edit.placeholder_text = "Filter by name or ID..."
	_search_edit.clear_button_enabled = true
	_search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_edit.text_changed.connect(func(_t: String) -> void: _apply_filter())
	bar.add_child(_search_edit)

	_dup_btn = Button.new()
	_dup_btn.text = "Duplicate Selected"
	_dup_btn.disabled = true
	_dup_btn.pressed.connect(_open_dup_dialog)
	bar.add_child(_dup_btn)

	var ref_btn := Button.new()
	ref_btn.text = "Refresh"
	ref_btn.pressed.connect(refresh)
	bar.add_child(ref_btn)

	var split := HSplitContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.split_offset = 280
	add_child(split)

	_list = ItemList.new()
	_list.custom_minimum_size = Vector2(220, 0)
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.item_selected.connect(_on_selected)
	split.add_child(_list)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(scroll)

	_form_box = VBoxContainer.new()
	_form_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_form_box.add_theme_constant_override(&"separation", 6)
	scroll.add_child(_form_box)

	_status_lbl = Label.new()
	_status_lbl.add_theme_color_override(&"font_color", COLOR_MUTED)
	add_child(_status_lbl)

	_dup_dialog = ConfirmationDialog.new()
	_dup_dialog.title = "Duplicate Item"
	var dbox := VBoxContainer.new()
	var dlbl := Label.new()
	dlbl.text = "New item name:"
	dbox.add_child(dlbl)
	_dup_name_edit = LineEdit.new()
	_dup_name_edit.custom_minimum_size = Vector2(280, 0)
	dbox.add_child(_dup_name_edit)
	_dup_dialog.add_child(dbox)
	_dup_dialog.confirmed.connect(_on_dup_confirmed)
	add_child(_dup_dialog)


func _set_mode(m: int) -> void:
	_mode = m as Mode
	for i in _mode_btns.size():
		_mode_btns[i].button_pressed = i == m
	_current = {}
	_dup_btn.disabled = true
	_clear_form()
	refresh()


func _apply_filter() -> void:
	var q := _search_edit.text.strip_edges().to_lower()
	_filtered.clear()
	_list.clear()
	for e in _entries:
		var res: Resource = e.resource
		var nm := String(res.get("display_name")) if "display_name" in res else String(e.file)
		var id_s := String(res.get("id")) if "id" in res else ""
		if q != "" and not (nm.to_lower().contains(q) or id_s.to_lower().contains(q)):
			continue
		_filtered.append(e)
		var suffix := ""
		if res is EquipmentData:
			var eq := res as EquipmentData
			suffix = " — %s" % eq.stat_line() if eq.stat_line() != "" else ""
		elif res is ConsumableData:
			suffix = " — %d cr" % (res as ConsumableData).price
		elif res is HeroData:
			suffix = " — HP %d" % (res as HeroData).max_hp
		_list.add_item("%s%s" % [nm, suffix])


func _on_selected(idx: int) -> void:
	if idx < 0 or idx >= _filtered.size():
		return
	_current = _filtered[idx]
	_dup_btn.disabled = _mode == Mode.HEROES
	_rebuild_form()


func _clear_form() -> void:
	for c in _form_box.get_children():
		c.queue_free()


func _rebuild_form() -> void:
	_clear_form()
	if _current.is_empty():
		return
	var path: String = _current.path
	var res: Resource = _current.resource

	var head := HBoxContainer.new()
	var plbl := Label.new()
	plbl.text = path
	plbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plbl.add_theme_color_override(&"font_color", COLOR_MUTED)
	head.add_child(plbl)

	var inspect_btn := Button.new()
	inspect_btn.text = "Open in Inspector"
	inspect_btn.pressed.connect(func() -> void: EditorInterface.edit_resource(load(path)))
	head.add_child(inspect_btn)

	var save_btn := Button.new()
	save_btn.text = "Save"
	save_btn.pressed.connect(_save_current)
	head.add_child(save_btn)
	_form_box.add_child(head)

	match _mode:
		Mode.EQUIPMENT:
			_build_equipment_form(res as EquipmentData)
		Mode.CONSUMABLES:
			_build_consumable_form(res as ConsumableData)
		Mode.HEROES:
			_build_hero_form(res as HeroData)


func _build_equipment_form(eq: EquipmentData) -> void:
	if eq == null:
		return
	_add_line("ID", String(eq.id), func(v: String) -> void: eq.id = StringName(v.strip_edges()))
	_add_line("Display Name", eq.display_name, func(v: String) -> void: eq.display_name = v)
	_add_enum("Slot", ["WEAPON", "BODY", "HEAD", "ACCESSORY"], int(eq.slot), func(v: int) -> void: eq.slot = v as EquipmentData.Slot)
	_add_line("Hero ID (weapons)", String(eq.hero_id), func(v: String) -> void: eq.hero_id = StringName(v.strip_edges()))
	_add_int("Attack", eq.attack, -100, 999, func(v: int) -> void: eq.attack = v)
	_add_int("Defence", eq.defense, -100, 999, func(v: int) -> void: eq.defense = v)
	_add_int("Max HP", eq.max_hp, -200, 999, func(v: int) -> void: eq.max_hp = v)
	_add_float("Speed Multiplier", eq.speed_mult, 0.5, 2.0, 0.05, func(v: float) -> void: eq.speed_mult = v)
	_add_float("Lifesteal (0–1)", eq.lifesteal, 0.0, 1.0, 0.02, func(v: float) -> void: eq.lifesteal = v)
	_add_int("Shop Price (0=not sold)", eq.shop_price, 0, 99999, func(v: int) -> void: eq.shop_price = v)
	_add_line("Shop After (mission/mark)", String(eq.shop_after), func(v: String) -> void: eq.shop_after = StringName(v.strip_edges()))
	_add_line("Element", String(eq.element), func(v: String) -> void: eq.element = StringName(v.strip_edges()))
	_add_text("Description", eq.description, func(v: String) -> void: eq.description = v)


func _build_consumable_form(c: ConsumableData) -> void:
	if c == null:
		return
	_add_line("ID", String(c.id), func(v: String) -> void: c.id = StringName(v.strip_edges()))
	_add_line("Display Name", c.display_name, func(v: String) -> void: c.display_name = v)
	_add_int("Shop Price", c.price, 0, 9999, func(v: int) -> void: c.price = v)
	_add_int("Max Stack", c.max_stack, 1, 99, func(v: int) -> void: c.max_stack = v)
	_add_float("Enemy Drop Weight", c.drop_weight, 0.0, 1.0, 0.02, func(v: float) -> void: c.drop_weight = v)
	_add_int("Heal Amount (HP)", c.heal_amount, 0, 9999, func(v: int) -> void: c.heal_amount = v)
	_add_float("Heal Fraction (0–1)", c.heal_fraction, 0.0, 1.0, 0.05, func(v: float) -> void: c.heal_fraction = v)
	var chk := CheckBox.new()
	chk.text = "Revives a fallen hero"
	chk.button_pressed = c.revives
	chk.toggled.connect(func(v: bool) -> void: c.revives = v)
	_form_box.add_child(chk)
	_add_text("Description", c.description, func(v: String) -> void: c.description = v)


func _build_hero_form(h: HeroData) -> void:
	if h == null:
		return
	_add_line("Display Name", h.display_name, func(v: String) -> void: h.display_name = v)
	_add_line("Field Note", h.field_note, func(v: String) -> void: h.field_note = v)
	_add_int("Max HP", h.max_hp, 10, 999, func(v: int) -> void: h.max_hp = v)
	_add_float("Crit Chance (0–1)", h.crit_chance, 0.0, 1.0, 0.01, func(v: float) -> void: h.crit_chance = v)
	_add_float("Run Speed", h.run_speed, 50.0, 500.0, 5.0, func(v: float) -> void: h.run_speed = v)
	_add_float("Jump Velocity", h.jump_velocity, 100.0, 900.0, 5.0, func(v: float) -> void: h.jump_velocity = v)
	_add_float("Gravity", h.gravity, 200.0, 3000.0, 10.0, func(v: float) -> void: h.gravity = v)
	_add_int("Extra Air Jumps", h.air_jumps, 0, 5, func(v: int) -> void: h.air_jumps = v)
	_add_float("HP Growth / Level", h.hp_growth, 0.0, 50.0, 0.5, func(v: float) -> void: h.hp_growth = v)
	_add_float("Attack Growth / Level", h.attack_growth, 0.0, 20.0, 0.1, func(v: float) -> void: h.attack_growth = v)
	_add_float("Defence Growth / Level", h.defense_growth, 0.0, 20.0, 0.1, func(v: float) -> void: h.defense_growth = v)

	var mv_hdr := Label.new()
	mv_hdr.text = "Moves (%d)" % h.moves.size()
	_form_box.add_child(mv_hdr)

	for m in h.moves:
		if m == null:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 6)
		var mlbl := Label.new()
		mlbl.text = String(m.id)
		mlbl.custom_minimum_size = Vector2(140, 0)
		row.add_child(mlbl)

		var dmg_lbl := Label.new()
		dmg_lbl.text = "DMG"
		row.add_child(dmg_lbl)
		var dmg := SpinBox.new()
		dmg.min_value = 0
		dmg.max_value = 999
		dmg.value = m.damage
		dmg.value_changed.connect(func(v: float) -> void: m.damage = int(v))
		row.add_child(dmg)

		if "poise_damage" in m:
			var p_lbl := Label.new()
			p_lbl.text = "Poise"
			row.add_child(p_lbl)
			var ps := SpinBox.new()
			ps.min_value = 0
			ps.max_value = 500
			ps.value = float(m.get("poise_damage"))
			ps.value_changed.connect(func(v: float) -> void: m.set("poise_damage", v))
			row.add_child(ps)

		_form_box.add_child(row)


func _save_current() -> void:
	if _current.is_empty():
		return
	var err := ResourceSaver.save(_current.resource, _current.path)
	if err == OK:
		_set_status("Saved %s." % _current.path, false)
		EditorInterface.get_resource_filesystem().scan()
		_apply_filter()
	else:
		_set_status("Save failed (error %d)." % err, true)


func _open_dup_dialog() -> void:
	if _current.is_empty():
		return
	var res: Resource = _current.resource
	_dup_name_edit.text = (String(res.get("display_name")) if "display_name" in res else "Copy") + " II"
	_dup_dialog.popup_centered()
	_dup_name_edit.grab_focus()


func _on_dup_confirmed() -> void:
	var nm := _dup_name_edit.text.strip_edges()
	var slug := StudioData.slugify(nm)
	if slug == "":
		_set_status("Please enter a valid name.", true)
		return
	var dir_path := StudioData.ITEMS_DIR if _mode == Mode.EQUIPMENT else StudioData.CONSUMABLES_DIR
	var dst := dir_path.path_join(slug + ".tres")
	if FileAccess.file_exists(dst):
		_set_status("%s already exists." % dst, true)
		return
	var err := StudioData.duplicate_resource(_current.path, dst, StringName(slug), nm)
	if err != OK:
		_set_status("Duplicate failed (error %d)." % err, true)
		return
	EditorInterface.get_resource_filesystem().scan()
	refresh()
	_set_status("Created %s." % dst, false)


# ------------------------------------------------------------------ form helpers

func _add_line(label: String, value: String, cb: Callable) -> void:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label
	lbl.custom_minimum_size = Vector2(160, 0)
	row.add_child(lbl)
	var ed := LineEdit.new()
	ed.text = value
	ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ed.text_changed.connect(cb)
	row.add_child(ed)
	_form_box.add_child(row)


func _add_text(label: String, value: String, cb: Callable) -> void:
	var lbl := Label.new()
	lbl.text = label
	_form_box.add_child(lbl)
	var ed := TextEdit.new()
	ed.text = value
	ed.custom_minimum_size = Vector2(0, 68)
	ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ed.text_changed.connect(func() -> void: cb.call(ed.text))
	_form_box.add_child(ed)


func _add_int(label: String, value: int, min_v: int, max_v: int, cb: Callable) -> void:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label
	lbl.custom_minimum_size = Vector2(160, 0)
	row.add_child(lbl)
	var sp := SpinBox.new()
	sp.min_value = min_v
	sp.max_value = max_v
	sp.value = value
	sp.value_changed.connect(func(v: float) -> void: cb.call(int(v)))
	row.add_child(sp)
	_form_box.add_child(row)


func _add_float(label: String, value: float, min_v: float, max_v: float, step: float, cb: Callable) -> void:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label
	lbl.custom_minimum_size = Vector2(160, 0)
	row.add_child(lbl)
	var sp := SpinBox.new()
	sp.min_value = min_v
	sp.max_value = max_v
	sp.step = step
	sp.value = value
	sp.value_changed.connect(cb)
	row.add_child(sp)
	_form_box.add_child(row)


func _add_enum(label: String, names: Array[String], current: int, cb: Callable) -> void:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label
	lbl.custom_minimum_size = Vector2(160, 0)
	row.add_child(lbl)
	var opt := OptionButton.new()
	for n in names:
		opt.add_item(n)
	opt.select(clampi(current, 0, names.size() - 1))
	opt.item_selected.connect(cb)
	row.add_child(opt)
	_form_box.add_child(row)


func _set_status(msg: String, is_err: bool) -> void:
	_status_lbl.text = msg
	_status_lbl.add_theme_color_override(&"font_color", COLOR_WARN if is_err else COLOR_OK)
