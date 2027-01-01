@tool
extends VBoxContainer
## Main-screen UI for viewing, filtering, validating and editing every line of
## dialogue in Beacon Heroes.

const COLOR_OK := Color(0.45, 0.85, 0.55)
const COLOR_WARN := Color(1.0, 0.45, 0.38)
const COLOR_DIR := Color(0.55, 0.72, 0.95)
const COLOR_MUTED := Color(0.68, 0.68, 0.74)

var _all_entries: Array[DialogueCatalog.Entry] = []
var _filtered_entries: Array[DialogueCatalog.Entry] = []
var _current: DialogueCatalog.Entry
var _working_lines := PackedStringArray()
var _dirty := false
var _pending_switch: DialogueCatalog.Entry

var _search_edit: LineEdit
var _category_opt: OptionButton
var _speaker_opt: OptionButton
var _overflow_chk: CheckBox
var _directions_chk: CheckBox
var _summary_lbl: Label
var _tree: Tree
var _header_lbl: Label
var _sub_header_lbl: Label
var _open_btn: Button
var _add_btn: Button
var _revert_btn: Button
var _save_btn: Button
var _readonly_lbl: Label
var _lines_box: VBoxContainer
var _status_lbl: Label
var _unsaved_dialog: ConfirmationDialog


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build_ui()


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_S and event.is_command_or_control_pressed():
			if _dirty:
				save_current()
				get_viewport().set_input_as_handled()


func has_unsaved_changes() -> bool:
	return _dirty


## Re-scans all project dialogue sources and refreshes the tree.
func refresh() -> void:
	var prev_key := _entry_key(_current) if _current else ""
	_all_entries = DialogueCatalog.collect_all()
	_rebuild_filter_options()
	_apply_filters(prev_key)
	_set_status("Loaded %d entries (%d lines)." % [_all_entries.size(), _count_lines(_all_entries)])


## Saves the currently edited entry to disk and syncs with any open scene.
func save_current() -> void:
	if _current == null or not _dirty:
		return
	var err := DialogueCatalog.save_entry(_current, _working_lines)
	if err != OK:
		_set_status("Save failed for %s (error %d)." % [_current.path, err], true)
		return
	_sync_open_scene(_current, _working_lines)
	_dirty = false
	_update_action_buttons()
	_refresh_selected_tree_label()
	_set_status("Saved %s (%s)." % [_current.file_label, _current.location])


# ------------------------------------------------------------------ UI setup

func _build_ui() -> void:
	# Toolbar
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 6)
	add_child(bar)

	var refresh_btn := Button.new()
	refresh_btn.text = "Refresh"
	refresh_btn.pressed.connect(refresh)
	bar.add_child(refresh_btn)

	_search_edit = LineEdit.new()
	_search_edit.placeholder_text = "Search text, speaker, file or node..."
	_search_edit.clear_button_enabled = true
	_search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_edit.text_changed.connect(func(_t: String) -> void: _apply_filters())
	bar.add_child(_search_edit)

	_category_opt = OptionButton.new()
	_category_opt.item_selected.connect(func(_i: int) -> void: _apply_filters())
	bar.add_child(_category_opt)

	_speaker_opt = OptionButton.new()
	_speaker_opt.item_selected.connect(func(_i: int) -> void: _apply_filters())
	bar.add_child(_speaker_opt)

	_overflow_chk = CheckBox.new()
	_overflow_chk.text = "Too long only"
	_overflow_chk.tooltip_text = "Show only entries with lines that exceed the StoryCaption box."
	_overflow_chk.toggled.connect(func(_on: bool) -> void: _apply_filters())
	bar.add_child(_overflow_chk)

	_directions_chk = CheckBox.new()
	_directions_chk.text = "Show @ directions"
	_directions_chk.button_pressed = true
	_directions_chk.toggled.connect(func(_on: bool) -> void: _rebuild_line_rows())
	bar.add_child(_directions_chk)

	_summary_lbl = Label.new()
	_summary_lbl.add_theme_color_override(&"font_color", COLOR_MUTED)
	bar.add_child(_summary_lbl)

	# Main split
	var split := HSplitContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.split_offset = 340
	add_child(split)

	_tree = Tree.new()
	_tree.hide_root = true
	_tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.custom_minimum_size = Vector2(260, 0)
	_tree.item_selected.connect(_on_tree_selected)
	split.add_child(_tree)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override(&"separation", 6)
	split.add_child(right)

	var header := HBoxContainer.new()
	header.add_theme_constant_override(&"separation", 6)
	right.add_child(header)

	var header_titles := VBoxContainer.new()
	header_titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(header_titles)

	_header_lbl = Label.new()
	_header_lbl.text = "Select a conversation on the left."
	_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_lbl.clip_text = true
	header_titles.add_child(_header_lbl)

	_sub_header_lbl = Label.new()
	_sub_header_lbl.text = ""
	_sub_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sub_header_lbl.clip_text = true
	_sub_header_lbl.add_theme_color_override(&"font_color", COLOR_MUTED)
	header_titles.add_child(_sub_header_lbl)

	_open_btn = Button.new()
	_open_btn.text = "Open in Editor"
	_open_btn.disabled = true
	_open_btn.pressed.connect(_on_open_in_editor)
	header.add_child(_open_btn)

	_add_btn = Button.new()
	_add_btn.text = "+ Add Line"
	_add_btn.disabled = true
	_add_btn.pressed.connect(_on_add_line)
	header.add_child(_add_btn)

	_revert_btn = Button.new()
	_revert_btn.text = "Revert"
	_revert_btn.disabled = true
	_revert_btn.pressed.connect(_on_revert)
	header.add_child(_revert_btn)

	_save_btn = Button.new()
	_save_btn.text = "Save"
	_save_btn.disabled = true
	_save_btn.pressed.connect(save_current)
	header.add_child(_save_btn)

	_readonly_lbl = Label.new()
	_readonly_lbl.text = "Hardcoded in GDScript — click 'Open in Editor' to edit this line directly in the Script editor."
	_readonly_lbl.add_theme_color_override(&"font_color", COLOR_DIR)
	_readonly_lbl.visible = false
	right.add_child(_readonly_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(scroll)

	_lines_box = VBoxContainer.new()
	_lines_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lines_box.add_theme_constant_override(&"separation", 4)
	scroll.add_child(_lines_box)

	_status_lbl = Label.new()
	_status_lbl.add_theme_color_override(&"font_color", COLOR_MUTED)
	add_child(_status_lbl)

	# Unsaved changes confirmation dialog
	_unsaved_dialog = ConfirmationDialog.new()
	_unsaved_dialog.title = "Unsaved Dialogue Changes"
	_unsaved_dialog.dialog_text = "Save your edits before switching to another entry?"
	_unsaved_dialog.ok_button_text = "Save"
	_unsaved_dialog.add_button("Discard", true, "discard")
	_unsaved_dialog.confirmed.connect(_on_unsaved_save)
	_unsaved_dialog.custom_action.connect(_on_unsaved_custom)
	add_child(_unsaved_dialog)


func _rebuild_filter_options() -> void:
	var prev_cat := _selected_option_meta(_category_opt)
	var prev_spk := _selected_option_meta(_speaker_opt)

	_category_opt.clear()
	_category_opt.add_item("All Sources")
	_category_opt.set_item_metadata(0, "")
	var cats := {}
	for e in _all_entries:
		cats[e.category] = true
	var cat_list: Array = cats.keys()
	cat_list.sort()
	for i in cat_list.size():
		var raw_cat := String(cat_list[i])
		_category_opt.add_item(DialogueCatalog.friendly_category(raw_cat))
		_category_opt.set_item_metadata(i + 1, raw_cat)
		if raw_cat == prev_cat:
			_category_opt.select(i + 1)

	_speaker_opt.clear()
	_speaker_opt.add_item("All Speakers")
	_speaker_opt.set_item_metadata(0, "")
	var speakers := DialogueCatalog.speakers_in(_all_entries)
	for i in speakers.size():
		_speaker_opt.add_item(speakers[i])
		_speaker_opt.set_item_metadata(i + 1, speakers[i])
		if speakers[i] == prev_spk:
			_speaker_opt.select(i + 1)


func _apply_filters(reselect_key := "") -> void:
	var query := _search_edit.text
	var category := _selected_option_meta(_category_opt)
	var speaker := _selected_option_meta(_speaker_opt)
	var only_overflow := _overflow_chk.button_pressed
	_filtered_entries = DialogueCatalog.filter_entries(_all_entries, query, speaker, category, only_overflow)
	_summary_lbl.text = "%d entries · %d lines" % [_filtered_entries.size(), _count_lines(_filtered_entries)]
	_rebuild_tree(reselect_key)


func _rebuild_tree(reselect_key := "") -> void:
	_tree.clear()
	var root := _tree.create_item()
	var cat_items := {}
	var file_items := {}
	var to_select: TreeItem = null

	for e in _filtered_entries:
		if not cat_items.has(e.category):
			var ci := _tree.create_item(root)
			ci.set_text(0, DialogueCatalog.friendly_category(e.category))
			ci.set_selectable(0, false)
			ci.set_custom_color(0, COLOR_DIR)
			cat_items[e.category] = ci

		var fkey := e.category + "|" + e.path
		if not file_items.has(fkey):
			var fi := _tree.create_item(cat_items[e.category])
			fi.set_text(0, e.friendly_file if e.friendly_file != "" else e.file_label)
			fi.set_tooltip_text(0, e.path)
			fi.set_selectable(0, false)
			file_items[fkey] = fi

		var item := _tree.create_item(file_items[fkey])
		item.set_metadata(0, e)
		_format_tree_item(item, e)
		if reselect_key != "" and _entry_key(e) == reselect_key:
			to_select = item

	if to_select:
		to_select.select(0)
		_load_entry(to_select.get_metadata(0))


func _format_tree_item(item: TreeItem, e: DialogueCatalog.Entry) -> void:
	var overflow := _has_overflow(e.lines)
	var prefix := ""
	if not e.editable:
		prefix = "[RO] "
	elif overflow:
		prefix = "! "
	if e.is_cutscene:
		prefix += "[Cutscene] "
	var title := e.friendly_name if e.friendly_name != "" else e.location
	var snippet := DialogueCatalog.preview_of(e.lines, 38)
	var suffix := " — \"%s\"" % snippet if snippet != "" else ""
	item.set_text(0, "%s%s%s (%d)" % [prefix, title, suffix, e.lines.size()])
	item.set_tooltip_text(0, "%s › %s\n%s (%s)" % [e.friendly_file, title, e.path, e.location])
	if overflow:
		item.set_custom_color(0, COLOR_WARN)
	elif not e.editable:
		item.set_custom_color(0, COLOR_MUTED)
	else:
		item.clear_custom_color(0)


func _on_tree_selected() -> void:
	var item := _tree.get_selected()
	if item == null:
		return
	var entry := item.get_metadata(0) as DialogueCatalog.Entry
	if entry == null or entry == _current:
		return
	if _dirty:
		_pending_switch = entry
		_unsaved_dialog.popup_centered()
		return
	_load_entry(entry)


func _on_unsaved_save() -> void:
	save_current()
	if _pending_switch:
		var next := _pending_switch
		_pending_switch = null
		_load_entry(next)


func _on_unsaved_custom(action: StringName) -> void:
	if action == &"discard":
		_unsaved_dialog.hide()
		_dirty = false
		if _pending_switch:
			var next := _pending_switch
			_pending_switch = null
			_load_entry(next)


func _load_entry(entry: DialogueCatalog.Entry) -> void:
	_current = entry
	_working_lines = entry.lines.duplicate()
	_dirty = false
	var file_title := entry.friendly_file if entry.friendly_file != "" else entry.file_label
	var conv_title := entry.friendly_name if entry.friendly_name != "" else entry.location
	_header_lbl.text = "%s  ›  %s" % [file_title, conv_title]
	_sub_header_lbl.text = "%s  (%s)" % [entry.path, entry.location]
	_readonly_lbl.visible = not entry.editable
	_update_action_buttons()
	_rebuild_line_rows()


func _rebuild_line_rows() -> void:
	for child in _lines_box.get_children():
		child.queue_free()
	if _current == null:
		return

	var show_dirs := _directions_chk.button_pressed
	for i in _working_lines.size():
		var line := _working_lines[i]
		var is_dir := StoryCaption.bare(line).begins_with("@")
		if is_dir and not show_dirs:
			continue

		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 4)
		_lines_box.add_child(row)

		var idx_lbl := Label.new()
		idx_lbl.text = "%2d" % (i + 1)
		idx_lbl.custom_minimum_size = Vector2(26, 0)
		idx_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		idx_lbl.add_theme_color_override(&"font_color", COLOR_MUTED)
		row.add_child(idx_lbl)

		var fit_lbl := Label.new()
		fit_lbl.custom_minimum_size = Vector2(40, 0)
		fit_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_update_fit_badge(fit_lbl, line)
		row.add_child(fit_lbl)

		var edit := LineEdit.new()
		edit.text = line
		edit.editable = _current.editable
		edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if is_dir:
			edit.add_theme_color_override(&"font_color", COLOR_DIR)
		edit.text_changed.connect(_on_line_changed.bind(i, fit_lbl))
		row.add_child(edit)

		if _current.editable:
			var up_btn := Button.new()
			up_btn.text = "↑"
			up_btn.disabled = i == 0
			up_btn.tooltip_text = "Move line up"
			up_btn.pressed.connect(_move_line.bind(i, i - 1))
			row.add_child(up_btn)

			var down_btn := Button.new()
			down_btn.text = "↓"
			down_btn.disabled = i == _working_lines.size() - 1
			down_btn.tooltip_text = "Move line down"
			down_btn.pressed.connect(_move_line.bind(i, i + 1))
			row.add_child(down_btn)

			var ins_btn := Button.new()
			ins_btn.text = "+"
			ins_btn.tooltip_text = "Insert line below"
			ins_btn.pressed.connect(_insert_line_after.bind(i))
			row.add_child(ins_btn)

			var del_btn := Button.new()
			del_btn.text = "×"
			del_btn.tooltip_text = "Delete line"
			del_btn.pressed.connect(_delete_line.bind(i))
			row.add_child(del_btn)


func _on_line_changed(new_text: String, idx: int, fit_lbl: Label) -> void:
	if idx < 0 or idx >= _working_lines.size():
		return
	_working_lines[idx] = new_text
	_update_fit_badge(fit_lbl, new_text)
	_mark_dirty()


func _move_line(from_idx: int, to_idx: int) -> void:
	if to_idx < 0 or to_idx >= _working_lines.size():
		return
	var tmp := _working_lines[from_idx]
	_working_lines[from_idx] = _working_lines[to_idx]
	_working_lines[to_idx] = tmp
	_mark_dirty()
	_rebuild_line_rows()


func _insert_line_after(idx: int) -> void:
	_working_lines.insert(idx + 1, "")
	_mark_dirty()
	_rebuild_line_rows()


func _delete_line(idx: int) -> void:
	if idx < 0 or idx >= _working_lines.size():
		return
	_working_lines.remove_at(idx)
	_mark_dirty()
	_rebuild_line_rows()


func _on_add_line() -> void:
	if _current == null or not _current.editable:
		return
	_working_lines.append("")
	_mark_dirty()
	_rebuild_line_rows()


func _on_revert() -> void:
	if _current == null:
		return
	_working_lines = _current.lines.duplicate()
	_dirty = false
	_update_action_buttons()
	_rebuild_line_rows()
	_set_status("Reverted unsaved changes.")


func _on_open_in_editor() -> void:
	if _current == null:
		return
	match _current.kind:
		"scene":
			EditorInterface.open_scene_from_path(_current.path)
			var root := EditorInterface.get_edited_scene_root()
			if root and root.scene_file_path == _current.path:
				var node := root if _current.node_path == "." else root.get_node_or_null(_current.node_path)
				if node:
					EditorInterface.get_selection().clear()
					EditorInterface.get_selection().add_node(node)
		"hub_talk", "quest", "boss":
			var res := load(_current.path)
			if res:
				EditorInterface.edit_resource(res)
		"script":
			var scr := load(_current.path) as Script
			if scr:
				EditorInterface.edit_script(scr, _current.script_line)


# ------------------------------------------------------------------ helpers

func _mark_dirty() -> void:
	_dirty = true
	_update_action_buttons()


func _update_action_buttons() -> void:
	var has_entry := _current != null
	var editable := has_entry and _current.editable
	_open_btn.disabled = not has_entry
	_add_btn.disabled = not editable or _current.is_single_line
	_revert_btn.disabled = not (_dirty and editable)
	_save_btn.disabled = not (_dirty and editable)
	_save_btn.text = "Save *" if _dirty else "Save"


func _update_fit_badge(lbl: Label, line: String) -> void:
	if StoryCaption.bare(line).begins_with("@"):
		lbl.text = "@"
		lbl.tooltip_text = "Stage direction"
		lbl.add_theme_color_override(&"font_color", COLOR_DIR)
	elif DialogueCatalog.line_fits(line):
		lbl.text = "OK"
		lbl.tooltip_text = "Fits inside StoryCaption box"
		lbl.add_theme_color_override(&"font_color", COLOR_OK)
	else:
		lbl.text = "LONG"
		lbl.tooltip_text = "Too long for the StoryCaption box (fails story_test)"
		lbl.add_theme_color_override(&"font_color", COLOR_WARN)


func _sync_open_scene(entry: DialogueCatalog.Entry, new_lines: PackedStringArray) -> void:
	if entry.kind != "scene":
		return
	var root := EditorInterface.get_edited_scene_root()
	if root == null or root.scene_file_path != entry.path:
		return
	var node := root if entry.node_path == "." else root.get_node_or_null(entry.node_path)
	if node:
		if entry.is_single_line:
			node.set(entry.property, new_lines[0] if not new_lines.is_empty() else "")
		else:
			node.set(entry.property, new_lines.duplicate())


func _refresh_selected_tree_label() -> void:
	var item := _tree.get_selected()
	if item and _current:
		_format_tree_item(item, _current)


func _set_status(msg: String, is_error := false) -> void:
	_status_lbl.text = msg
	_status_lbl.add_theme_color_override(&"font_color", COLOR_WARN if is_error else COLOR_MUTED)


static func _selected_option_meta(opt: OptionButton) -> String:
	if opt.selected < 0:
		return ""
	return String(opt.get_item_metadata(opt.selected))


static func _entry_key(e: DialogueCatalog.Entry) -> String:
	return "%s|%s|%s|%d|%d" % [e.kind, e.path, e.location, e.talk_index, e.more_index]


static func _has_overflow(lines: PackedStringArray) -> bool:
	for line in lines:
		if not DialogueCatalog.line_fits(line):
			return true
	return false


static func _count_lines(entries: Array[DialogueCatalog.Entry]) -> int:
	var total := 0
	for e in entries:
		total += e.lines.size()
	return total
