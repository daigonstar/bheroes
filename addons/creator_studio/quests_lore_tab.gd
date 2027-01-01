@tool
extends VBoxContainer
## Quests, Lore Notes & Collectables form editor with dropdowns and validation.

enum Mode { QUESTS, LORE, COLLECTABLES }

const COLOR_WARN := Color(1.0, 0.5, 0.35)
const COLOR_OK := Color(0.45, 0.85, 0.55)
const COLOR_MUTED := Color(0.68, 0.68, 0.74)

var _mode := Mode.QUESTS
var _entries: Array[Dictionary] = []
var _filtered: Array[Dictionary] = []
var _current: Dictionary = {}

var _mode_btns: Array[Button] = []
var _search_edit: LineEdit
var _list: ItemList
var _form_box: VBoxContainer
var _status_lbl: Label
var _new_dialog: ConfirmationDialog
var _new_name_edit: LineEdit


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build_ui()


func refresh() -> void:
	match _mode:
		Mode.QUESTS:
			_entries = StudioData.list_quests()
		Mode.LORE:
			_entries = StudioData.list_lore()
		Mode.COLLECTABLES:
			_entries = StudioData.list_collectables()
	_apply_filter()


func _build_ui() -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 6)
	add_child(bar)

	var labels := ["Quests", "Lore Notes", "Collectables"]
	for i in labels.size():
		var b := Button.new()
		b.text = labels[i]
		b.toggle_mode = true
		b.button_pressed = i == 0
		b.pressed.connect(_set_mode.bind(i))
		bar.add_child(b)
		_mode_btns.append(b)

	_search_edit = LineEdit.new()
	_search_edit.placeholder_text = "Filter by title, ID or ward..."
	_search_edit.clear_button_enabled = true
	_search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_edit.text_changed.connect(func(_t: String) -> void: _apply_filter())
	bar.add_child(_search_edit)

	var new_btn := Button.new()
	new_btn.text = "+ New"
	new_btn.pressed.connect(_open_new_dialog)
	bar.add_child(new_btn)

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

	_new_dialog = ConfirmationDialog.new()
	_new_dialog.title = "Create New Entry"
	var dlg_box := VBoxContainer.new()
	var dlg_lbl := Label.new()
	dlg_lbl.text = "Title (used to generate the filename and ID):"
	dlg_box.add_child(dlg_lbl)
	_new_name_edit = LineEdit.new()
	_new_name_edit.placeholder_text = "e.g. Lantern on the Roof"
	_new_name_edit.custom_minimum_size = Vector2(300, 0)
	dlg_box.add_child(_new_name_edit)
	_new_dialog.add_child(dlg_box)
	_new_dialog.confirmed.connect(_on_create_confirmed)
	add_child(_new_dialog)


func _set_mode(m: int) -> void:
	_mode = m as Mode
	for i in _mode_btns.size():
		_mode_btns[i].button_pressed = i == m
	_current = {}
	_clear_form()
	refresh()


func _apply_filter() -> void:
	var q := _search_edit.text.strip_edges().to_lower()
	_filtered.clear()
	_list.clear()
	for e in _entries:
		var res: Resource = e.resource
		var title := String(res.get("title")) if "title" in res else String(e.file)
		var id_s := String(res.get("id")) if "id" in res else ""
		var ward_s := String(res.get("ward")) if "ward" in res else ""
		if q != "" and not (title.to_lower().contains(q) or id_s.to_lower().contains(q) or ward_s.to_lower().contains(q) or String(e.file).to_lower().contains(q)):
			continue
		_filtered.append(e)
		var label := "%s  (%s)" % [title if title != "" else e.file, id_s]
		if _mode == Mode.QUESTS and not StudioData.validate_quest(res as QuestData).is_empty():
			label = "! " + label
		_list.add_item(label)


func _on_selected(idx: int) -> void:
	if idx < 0 or idx >= _filtered.size():
		return
	_current = _filtered[idx]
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
	var path_lbl := Label.new()
	path_lbl.text = path
	path_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	path_lbl.add_theme_color_override(&"font_color", COLOR_MUTED)
	head.add_child(path_lbl)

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
		Mode.QUESTS:
			_build_quest_form(res as QuestData)
		Mode.LORE:
			_build_lore_form(res as LoreData)
		Mode.COLLECTABLES:
			_build_collectable_form(res as CollectableData)


func _build_quest_form(q: QuestData) -> void:
	if q == null:
		return
	var warnings := StudioData.validate_quest(q)
	if not warnings.is_empty():
		var w_lbl := Label.new()
		w_lbl.text = "Check: " + " | ".join(warnings)
		w_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		w_lbl.add_theme_color_override(&"font_color", COLOR_WARN)
		_form_box.add_child(w_lbl)

	_add_line_field("ID", String(q.id), func(v: String) -> void: q.id = StringName(v.strip_edges()))
	_add_line_field("Title", q.title, func(v: String) -> void: q.title = v)
	_add_dropdown_field("Ward", StudioData.list_ward_ids(), q.ward, false, func(v: StringName) -> void: q.ward = v)
	_add_dropdown_field("Hero (optional)", StudioData.list_hero_ids(), q.hero, true, func(v: StringName) -> void: q.hero = v)
	_add_line_field("Giver", q.giver, func(v: String) -> void: q.giver = v)
	_add_line_field("Place", q.place, func(v: String) -> void: q.place = v)
	_add_text_field("Summary", q.summary, func(v: String) -> void: q.summary = v)
	_add_text_field("Ending", q.ending, func(v: String) -> void: q.ending = v)

	_add_dropdown_field("Reward Item", StudioData.list_item_ids(), q.reward_item, true, func(v: StringName) -> void: q.reward_item = v)
	_add_int_field("Reward Credits", q.reward_credits, 0, 99999, func(v: int) -> void: q.reward_credits = v)
	_add_int_field("Reward XP", q.reward_xp, 0, 99999, func(v: int) -> void: q.reward_xp = v)
	_add_bool_field("Pinned on Courier Board", q.board, func(v: bool) -> void: q.board = v)

	var step_hdr := HBoxContainer.new()
	var sh_lbl := Label.new()
	sh_lbl.text = "Steps (%d)" % q.steps.size()
	sh_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	step_hdr.add_child(sh_lbl)
	var add_step_btn := Button.new()
	add_step_btn.text = "+ Add Step"
	add_step_btn.pressed.connect(func() -> void:
		var s := QuestStep.new()
		s.text = "New step"
		s.needs = [StringName("%s_step_%d" % [q.id, q.steps.size() + 1])]
		q.steps.append(s)
		_rebuild_form())
	step_hdr.add_child(add_step_btn)
	_form_box.add_child(step_hdr)

	for i in q.steps.size():
		var step := q.steps[i]
		if step == null:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 4)
		var txt := LineEdit.new()
		txt.text = step.text
		txt.placeholder_text = "Step description"
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt.text_changed.connect(func(v: String) -> void: step.text = v)
		row.add_child(txt)

		var needs_str := ", ".join(Array(step.needs).map(func(n: StringName) -> String: return String(n)))
		var needs_ed := LineEdit.new()
		needs_ed.text = needs_str
		needs_ed.placeholder_text = "marks (comma-separated)"
		needs_ed.custom_minimum_size = Vector2(180, 0)
		needs_ed.text_changed.connect(func(v: String) -> void:
			var arr: Array[StringName] = []
			for part in v.split(",", false):
				var p := part.strip_edges()
				if p != "":
					arr.append(StringName(p))
			step.needs = arr)
		row.add_child(needs_ed)

		var del_btn := Button.new()
		del_btn.text = "×"
		del_btn.pressed.connect(func() -> void:
			q.steps.remove_at(i)
			_rebuild_form())
		row.add_child(del_btn)
		_form_box.add_child(row)


func _build_lore_form(l: LoreData) -> void:
	if l == null:
		return
	_add_line_field("ID", String(l.id), func(v: String) -> void: l.id = StringName(v.strip_edges()))
	_add_line_field("Title", l.title, func(v: String) -> void: l.title = v)
	_add_line_field("Location", l.location, func(v: String) -> void: l.location = v)
	_add_line_field("Category", l.category, func(v: String) -> void: l.category = v)
	_add_text_field("Body", l.body, func(v: String) -> void: l.body = v, 140)
	_add_color_field("Accent Colour", l.accent, func(v: Color) -> void: l.accent = v)


func _build_collectable_form(c: CollectableData) -> void:
	if c == null:
		return
	_add_line_field("ID", String(c.id), func(v: String) -> void: c.id = StringName(v.strip_edges()))
	_add_line_field("Title", c.title, func(v: String) -> void: c.title = v)
	_add_dropdown_field("Ward", StudioData.list_ward_ids(), c.ward, false, func(v: StringName) -> void: c.ward = v)
	_add_enum_field("Kind", ["KEEPSAKE", "EMBER_CORE", "MEMORY"], int(c.kind), func(v: int) -> void: c.kind = v as CollectableData.Kind)
	_add_line_field("Set Name", c.set_name, func(v: String) -> void: c.set_name = v)
	_add_line_field("Behind Field Move", String(c.behind), func(v: String) -> void: c.behind = StringName(v.strip_edges()))
	_add_text_field("Body", c.body, func(v: String) -> void: c.body = v, 100)
	_add_color_field("Colour", c.color, func(v: Color) -> void: c.color = v)


func _save_current() -> void:
	if _current.is_empty():
		return
	var err := ResourceSaver.save(_current.resource, _current.path)
	if err == OK:
		_set_status("Saved %s." % _current.path, false)
		EditorInterface.get_resource_filesystem().scan()
		_apply_filter()
		_rebuild_form()
	else:
		_set_status("Save failed (error %d)." % err, true)


func _open_new_dialog() -> void:
	_new_name_edit.text = ""
	_new_dialog.popup_centered()
	_new_name_edit.grab_focus()


func _on_create_confirmed() -> void:
	var title := _new_name_edit.text.strip_edges()
	var slug := StudioData.slugify(title)
	if slug == "":
		_set_status("Please enter a valid title.", true)
		return
	var dir_path := StudioData.QUESTS_DIR if _mode == Mode.QUESTS else (StudioData.LORE_DIR if _mode == Mode.LORE else StudioData.COLLECTABLES_DIR)
	var out_path := dir_path.path_join(slug + ".tres")
	if FileAccess.file_exists(out_path):
		_set_status("%s already exists." % out_path, true)
		return
	var res: Resource
	var default_ward := &"cinder_ward"
	match _mode:
		Mode.QUESTS:
			res = StudioData.make_new_quest(StringName(slug), title, default_ward)
		Mode.LORE:
			res = StudioData.make_new_lore(StringName(slug), title, "Cinder Ward")
		Mode.COLLECTABLES:
			res = StudioData.make_new_collectable(StringName(slug), title, default_ward)
	var err := ResourceSaver.save(res, out_path)
	if err != OK:
		_set_status("Could not create %s (error %d)." % [out_path, err], true)
		return
	EditorInterface.get_resource_filesystem().scan()
	refresh()
	_set_status("Created %s." % out_path, false)


# ------------------------------------------------------------------ form helpers

func _add_line_field(label: String, value: String, on_change: Callable) -> void:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label
	lbl.custom_minimum_size = Vector2(140, 0)
	row.add_child(lbl)
	var ed := LineEdit.new()
	ed.text = value
	ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ed.text_changed.connect(on_change)
	row.add_child(ed)
	_form_box.add_child(row)


func _add_text_field(label: String, value: String, on_change: Callable, height := 72) -> void:
	var lbl := Label.new()
	lbl.text = label
	_form_box.add_child(lbl)
	var ed := TextEdit.new()
	ed.text = value
	ed.custom_minimum_size = Vector2(0, height)
	ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ed.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	ed.text_changed.connect(func() -> void: on_change.call(ed.text))
	_form_box.add_child(ed)


func _add_int_field(label: String, value: int, min_v: int, max_v: int, on_change: Callable) -> void:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label
	lbl.custom_minimum_size = Vector2(140, 0)
	row.add_child(lbl)
	var sp := SpinBox.new()
	sp.min_value = min_v
	sp.max_value = max_v
	sp.value = value
	sp.value_changed.connect(func(v: float) -> void: on_change.call(int(v)))
	row.add_child(sp)
	_form_box.add_child(row)


func _add_bool_field(label: String, value: bool, on_change: Callable) -> void:
	var chk := CheckBox.new()
	chk.text = label
	chk.button_pressed = value
	chk.toggled.connect(on_change)
	_form_box.add_child(chk)


func _add_color_field(label: String, value: Color, on_change: Callable) -> void:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label
	lbl.custom_minimum_size = Vector2(140, 0)
	row.add_child(lbl)
	var cp := ColorPickerButton.new()
	cp.color = value
	cp.custom_minimum_size = Vector2(80, 26)
	cp.color_changed.connect(on_change)
	row.add_child(cp)
	_form_box.add_child(row)


func _add_dropdown_field(label: String, options: Array[StringName], current: StringName, allow_empty: bool, on_change: Callable) -> void:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label
	lbl.custom_minimum_size = Vector2(140, 0)
	row.add_child(lbl)
	var opt := OptionButton.new()
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var idx := 0
	if allow_empty:
		opt.add_item("(None)")
		opt.set_item_metadata(0, &"")
		idx = 1
	var selected := 0 if allow_empty else -1
	for item_id in options:
		opt.add_item(String(item_id))
		opt.set_item_metadata(idx, item_id)
		if item_id == current:
			selected = idx
		idx += 1
	if selected >= 0:
		opt.select(selected)
	opt.item_selected.connect(func(i: int) -> void: on_change.call(StringName(opt.get_item_metadata(i))))
	row.add_child(opt)
	_form_box.add_child(row)


func _add_enum_field(label: String, names: Array[String], current: int, on_change: Callable) -> void:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label
	lbl.custom_minimum_size = Vector2(140, 0)
	row.add_child(lbl)
	var opt := OptionButton.new()
	for i in names.size():
		opt.add_item(names[i])
	opt.select(clampi(current, 0, names.size() - 1))
	opt.item_selected.connect(on_change)
	row.add_child(opt)
	_form_box.add_child(row)


func _set_status(msg: String, is_err: bool) -> void:
	_status_lbl.text = msg
	_status_lbl.add_theme_color_override(&"font_color", COLOR_WARN if is_err else COLOR_OK)
