@tool
class_name CutsceneDirectorPanel
extends VBoxContainer
## Main screen UI for the Cutscene Director plugin:
##   Left   — searchable tree of every cutscene across the whole game
##   Centre — colour-coded cue list with Add / Reorder / Duplicate / Delete
##   Right  — visual Cue Editor, Film Shot Editor & Scene Settings

const CATEGORY_COLORS := {
	"dialogue": Color(0.95, 0.94, 0.98),
	"animation": Color(0.62, 0.88, 1.0),
	"movement": Color(0.65, 0.95, 0.72),
	"cast": Color(1.0, 0.84, 0.56),
	"audio": Color(0.95, 0.68, 1.0),
	"camera": Color(0.68, 0.78, 1.0),
	"timing": Color(0.76, 0.76, 0.82),
	"story": Color(1.0, 0.72, 0.62),
	"other": Color(0.8, 0.8, 0.8),
}

var _undo_redo: EditorUndoRedoManager
var _catalogue: Array[Dictionary] = []
var _node: Node
var _track := ""
var _selected_idx := -1
var _warnings_by_idx := {}  # int -> Array[String]
var _updating := false
var _editing_in_place := false

var _active_label: Label
var _track_opt: OptionButton
var _status_label: Label
var _search_edit: LineEdit
var _browser: Tree
var _cue_list: ItemList
var _tabs: TabContainer
var _cue_editor: CutsceneCueEditor
var _film_editor: CutsceneFilmShotEditor
var _settings_box: VBoxContainer
var _audio_player: AudioStreamPlayer
var _more_menu: MenuButton


func setup(undo_redo: EditorUndoRedoManager) -> void:
	_undo_redo = undo_redo
	_build_ui()
	refresh_catalogue()


func stop_audio() -> void:
	if is_instance_valid(_audio_player):
		_audio_player.stop()


## Called by the EditorPlugin when the user selects a node in the Scene Tree.
func inspect_node(node: Node) -> void:
	if node == null:
		return
	var kind := CutsceneCatalogue.kind_for_node(node)
	if kind == "":
		return
	_bind_node(node)


func refresh_catalogue() -> void:
	CutsceneCatalogue.clear_cache()
	_catalogue = CutsceneCatalogue.scan_cutscenes()
	_populate_browser()


# ------------------------------------------------------------------ UI layout

func _build_ui() -> void:
	size_flags_horizontal = SIZE_EXPAND_FILL
	size_flags_vertical = SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 6)

	_audio_player = AudioStreamPlayer.new()
	add_child(_audio_player)

	# Top toolbar.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)

	var title := Label.new()
	title.text = "Cutscene Director"
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.54))
	top.add_child(title)

	_active_label = Label.new()
	_active_label.text = "No cutscene selected — pick one on the left"
	_active_label.size_flags_horizontal = SIZE_EXPAND_FILL
	_active_label.clip_text = true
	top.add_child(_active_label)

	var track_lbl := Label.new()
	track_lbl.text = "Track:"
	top.add_child(track_lbl)

	_track_opt = OptionButton.new()
	_track_opt.custom_minimum_size = Vector2(140, 0)
	_track_opt.item_selected.connect(_on_track_selected)
	top.add_child(_track_opt)

	_status_label = Label.new()
	_status_label.text = ""
	top.add_child(_status_label)

	var save_btn := Button.new()
	save_btn.text = "Save Scene"
	save_btn.pressed.connect(func() -> void: EditorInterface.save_scene())
	top.add_child(save_btn)

	var refresh_btn := Button.new()
	refresh_btn.text = "Refresh List"
	refresh_btn.pressed.connect(refresh_catalogue)
	top.add_child(refresh_btn)

	add_child(top)
	add_child(HSeparator.new())

	# 3-column split: Browser | Cue List | Visual Inspector.
	var outer := HSplitContainer.new()
	outer.size_flags_vertical = SIZE_EXPAND_FILL
	outer.split_offset = 250
	add_child(outer)

	outer.add_child(_build_browser_pane())

	var inner := HSplitContainer.new()
	inner.size_flags_horizontal = SIZE_EXPAND_FILL
	inner.size_flags_vertical = SIZE_EXPAND_FILL
	inner.split_offset = 420
	outer.add_child(inner)

	inner.add_child(_build_cue_list_pane())
	inner.add_child(_build_inspector_pane())


func _build_browser_pane() -> VBoxContainer:
	var pane := VBoxContainer.new()
	pane.custom_minimum_size = Vector2(210, 0)
	pane.size_flags_vertical = SIZE_EXPAND_FILL

	var lbl := Label.new()
	lbl.text = "All Cutscenes"
	pane.add_child(lbl)

	_search_edit = LineEdit.new()
	_search_edit.placeholder_text = "Filter cutscenes..."
	_search_edit.clear_button_enabled = true
	_search_edit.text_changed.connect(func(_t: String) -> void: _populate_browser())
	pane.add_child(_search_edit)

	_browser = Tree.new()
	_browser.size_flags_vertical = SIZE_EXPAND_FILL
	_browser.hide_root = true
	_browser.item_activated.connect(_on_browser_open)
	_browser.item_selected.connect(_on_browser_open)
	pane.add_child(_browser)
	return pane


func _build_cue_list_pane() -> VBoxContainer:
	var pane := VBoxContainer.new()
	pane.custom_minimum_size = Vector2(300, 0)
	pane.size_flags_horizontal = SIZE_EXPAND_FILL
	pane.size_flags_vertical = SIZE_EXPAND_FILL

	var add_bar := HFlowContainer.new()
	add_bar.add_theme_constant_override("h_separation", 4)
	add_bar.add_theme_constant_override("v_separation", 4)
	for spec: Array in [
		["+ Dialogue", "dialogue"],
		["+ Anim", "act"],
		["+ Walk", "walk"],
		["+ Music", "music"],
		["+ Sound", "sound"],
		["+ Camera", "camera"],
		["+ Cast", "cast"],
		["+ Wait", "wait"],
		["+ Fade", "fade"],
	]:
		var btn := Button.new()
		btn.text = spec[0]
		var verb: String = spec[1]
		btn.pressed.connect(func() -> void: _add_cue(verb))
		add_bar.add_child(btn)

	_more_menu = MenuButton.new()
	_more_menu.text = "+ More..."
	var pop := _more_menu.get_popup()
	var more_verbs := ["face", "drop", "leap", "fly", "gone", "follow", "shake", "hero", "hide", "clear", "mark", "join", "cue", "film"]
	for i in more_verbs.size():
		pop.add_item("@" + more_verbs[i], i)
	pop.id_pressed.connect(func(id: int) -> void: _add_cue(more_verbs[id]))
	add_bar.add_child(_more_menu)
	pane.add_child(add_bar)

	var edit_bar := HBoxContainer.new()
	for spec: Array in [
		["Move Up", _move_up],
		["Move Down", _move_down],
		["Duplicate", _duplicate_cue],
		["Delete", _delete_cue],
	]:
		var btn := Button.new()
		btn.text = spec[0]
		btn.pressed.connect(spec[1])
		edit_bar.add_child(btn)
	pane.add_child(edit_bar)

	_cue_list = ItemList.new()
	_cue_list.size_flags_vertical = SIZE_EXPAND_FILL
	_cue_list.allow_reselect = true
	_cue_list.item_selected.connect(_on_cue_selected)
	pane.add_child(_cue_list)
	return pane


func _build_inspector_pane() -> TabContainer:
	_tabs = TabContainer.new()
	_tabs.custom_minimum_size = Vector2(320, 0)
	_tabs.size_flags_horizontal = SIZE_EXPAND_FILL
	_tabs.size_flags_vertical = SIZE_EXPAND_FILL

	_cue_editor = CutsceneCueEditor.new()
	_cue_editor.name = "Cue"
	_cue_editor.cue_changed.connect(_on_cue_edited)
	_cue_editor.preview_music_requested.connect(_play_music_preview)
	_cue_editor.preview_sfx_requested.connect(_play_sfx_preview)
	_cue_editor.stop_audio_requested.connect(stop_audio)
	_tabs.add_child(_cue_editor)

	_film_editor = CutsceneFilmShotEditor.new()
	_film_editor.name = "Film Shot"
	_film_editor.property_edit_requested.connect(_commit_node_property)
	_film_editor.preview_music_requested.connect(_play_music_preview)
	_film_editor.preview_sfx_requested.connect(_play_sfx_preview)
	_film_editor.stop_audio_requested.connect(stop_audio)
	_tabs.add_child(_film_editor)

	var settings_scroll := ScrollContainer.new()
	settings_scroll.name = "Scene Settings"
	settings_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_settings_box = VBoxContainer.new()
	_settings_box.size_flags_horizontal = SIZE_EXPAND_FILL
	_settings_box.add_theme_constant_override("separation", 8)
	settings_scroll.add_child(_settings_box)
	_tabs.add_child(settings_scroll)

	_tabs.set_tab_hidden(1, true)
	return _tabs


# ------------------------------------------------------------------ browser

func _populate_browser() -> void:
	_browser.clear()
	var root := _browser.create_item()
	var filter := _search_edit.text.strip_edges().to_lower()
	var groups := {}  # scene_path -> TreeItem

	for item: Dictionary in _catalogue:
		var haystack := ("%s %s %s" % [item.scene_label, item.node_name, item.kind]).to_lower()
		if filter != "" and not (filter in haystack):
			continue
		var group: TreeItem = groups.get(item.scene_path)
		if group == null:
			group = _browser.create_item(root)
			group.set_text(0, String(item.scene_label))
			group.set_selectable(0, false)
			group.set_custom_color(0, Color(0.95, 0.84, 0.56))
			groups[item.scene_path] = group
		var leaf := _browser.create_item(group)
		var tag := "" if item.kind == "StoryScene" else "  [%s]" % item.kind
		leaf.set_text(0, "%s%s" % [item.node_name, tag])
		leaf.set_metadata(0, item)


func _on_browser_open() -> void:
	var item := _browser.get_selected()
	if item == null:
		return
	var meta: Variant = item.get_metadata(0)
	if not (meta is Dictionary):
		return
	var scene_path := String(meta.scene_path)
	var node_path := String(meta.node_path)

	var current_root := EditorInterface.get_edited_scene_root()
	if current_root == null or current_root.scene_file_path != scene_path:
		EditorInterface.open_scene_from_path(scene_path)
		current_root = EditorInterface.get_edited_scene_root()
	if current_root == null:
		return
	var target: Node = current_root if node_path == "." else current_root.get_node_or_null(node_path)
	if target == null:
		return
	var sel := EditorInterface.get_selection()
	sel.clear()
	sel.add_node(target)
	_bind_node(target)


# ------------------------------------------------------------------ binding & cue list

func _bind_node(node: Node) -> void:
	_node = node
	_selected_idx = -1
	var kind := CutsceneCatalogue.kind_for_node(node)
	var scene_name := node.owner.scene_file_path.get_file() if node.owner else node.scene_file_path.get_file()
	_active_label.text = "%s  ->  %s  (%s)" % [scene_name, node.name, kind]

	var tracks := CutsceneCatalogue.tracks_for_node(node)
	_updating = true
	_track_opt.clear()
	for i in tracks.size():
		_track_opt.add_item(tracks[i], i)
	_track = tracks[0] if not tracks.is_empty() else ""
	_track_opt.disabled = tracks.size() <= 1
	_updating = false

	var is_shot := node is FilmShot
	_tabs.set_tab_hidden(1, not is_shot)
	if is_shot:
		_film_editor.set_shot(node as FilmShot)

	_rebuild_settings()
	_refresh_cue_list()


func _on_track_selected(idx: int) -> void:
	if _updating:
		return
	_track = _track_opt.get_item_text(idx)
	_selected_idx = -1
	_refresh_cue_list()


func _current_entries() -> PackedStringArray:
	if not is_instance_valid(_node) or _track == "":
		return PackedStringArray()
	var val: Variant = _node.get(_track)
	return val as PackedStringArray if val is PackedStringArray else PackedStringArray()


func _refresh_cue_list() -> void:
	_cue_list.clear()
	_warnings_by_idx.clear()
	if not is_instance_valid(_node):
		_cue_editor.clear_cue()
		_status_label.text = ""
		return

	if _node is StoryFilm:
		_status_label.text = "Pick a FilmShot below to edit it"
		for child in _node.get_children():
			if child is FilmShot:
				var idx := _cue_list.add_item("Shot: %s  (%d lines)" % [child.name, (child as FilmShot).lines.size()])
				_cue_list.set_item_metadata(idx, child)
		_cue_editor.clear_cue()
		return

	var entries := _current_entries()
	var room_actors := CutsceneCatalogue.room_actors_for_node(_node)
	var warnings := CutsceneModel.validate(entries, room_actors)
	for w: Dictionary in warnings:
		var wi := int(w.index)
		if not _warnings_by_idx.has(wi):
			_warnings_by_idx[wi] = []
		_warnings_by_idx[wi].append(String(w.message))

	if warnings.is_empty():
		_status_label.text = "%d cues — OK" % entries.size()
		_status_label.add_theme_color_override("font_color", Color(0.55, 0.9, 0.62))
	else:
		_status_label.text = "%d cues — %d warning(s)" % [entries.size(), warnings.size()]
		_status_label.add_theme_color_override("font_color", Color(1.0, 0.65, 0.3))

	for i in entries.size():
		var cue := CutsceneModel.parse_entry(entries[i])
		var warn_mark := "[!] " if _warnings_by_idx.has(i) else ""
		var label := "%02d. %s%s" % [i + 1, warn_mark, CutsceneModel.summary(cue)]
		var item_idx := _cue_list.add_item(label)
		var cat := CutsceneModel.category(cue)
		var col: Color = Color(1.0, 0.52, 0.36) if _warnings_by_idx.has(i) else CATEGORY_COLORS.get(cat, Color.WHITE)
		_cue_list.set_item_custom_fg_color(item_idx, col)
		if _warnings_by_idx.has(i):
			_cue_list.set_item_tooltip(item_idx, "\n".join(PackedStringArray(_warnings_by_idx[i])))

	if _selected_idx >= 0 and _selected_idx < entries.size():
		_cue_list.select(_selected_idx)
		if not _editing_in_place:
			_load_selected_cue()
	else:
		_selected_idx = -1
		if not _editing_in_place:
			_cue_editor.clear_cue()


func _on_cue_selected(index: int) -> void:
	if _node is StoryFilm:
		var shot: Variant = _cue_list.get_item_metadata(index)
		if shot is FilmShot:
			var sel := EditorInterface.get_selection()
			sel.clear()
			sel.add_node(shot)
			_bind_node(shot)
		return
	_selected_idx = index
	_load_selected_cue()


func _load_selected_cue() -> void:
	var entries := _current_entries()
	if _selected_idx < 0 or _selected_idx >= entries.size():
		_cue_editor.clear_cue()
		return
	var room_actors := CutsceneCatalogue.room_actors_for_node(_node)
	var actors := CutsceneModel.actors_before(entries, _selected_idx, room_actors)
	var warn := "\n".join(PackedStringArray(_warnings_by_idx.get(_selected_idx, [])))
	_cue_editor.set_cue(entries[_selected_idx], actors, warn)


# ------------------------------------------------------------------ cue edits (with Undo/Redo)

func _on_cue_edited(formatted: String) -> void:
	if not is_instance_valid(_node) or _track == "" or _selected_idx < 0:
		return
	var entries := _current_entries()
	if _selected_idx >= entries.size() or entries[_selected_idx] == formatted:
		return
	var updated := entries.duplicate()
	updated[_selected_idx] = formatted
	_editing_in_place = true
	_commit_entries(updated, "Edit cutscene cue", UndoRedo.MERGE_ENDS)
	_editing_in_place = false


func _add_cue(kind_or_verb: String) -> void:
	if not is_instance_valid(_node) or _track == "":
		return
	var entries := _current_entries()
	var insert_at := _selected_idx + 1 if _selected_idx >= 0 else entries.size()
	var actors := CutsceneModel.actors_before(entries, insert_at, CutsceneCatalogue.room_actors_for_node(_node))
	var default_actor := String(actors.keys()[0]) if not actors.is_empty() else "RENJI"
	var new_line := CutsceneModel.format_entry(CutsceneModel.make_default(kind_or_verb, default_actor))
	var updated := entries.duplicate()
	updated.insert(insert_at, new_line)
	_selected_idx = insert_at
	_commit_entries(updated, "Add cutscene cue")


func _move_up() -> void:
	if _selected_idx <= 0:
		return
	var updated := _current_entries().duplicate()
	var tmp := updated[_selected_idx]
	updated[_selected_idx] = updated[_selected_idx - 1]
	updated[_selected_idx - 1] = tmp
	_selected_idx -= 1
	_commit_entries(updated, "Move cue up")


func _move_down() -> void:
	var entries := _current_entries()
	if _selected_idx < 0 or _selected_idx >= entries.size() - 1:
		return
	var updated := entries.duplicate()
	var tmp := updated[_selected_idx]
	updated[_selected_idx] = updated[_selected_idx + 1]
	updated[_selected_idx + 1] = tmp
	_selected_idx += 1
	_commit_entries(updated, "Move cue down")


func _duplicate_cue() -> void:
	var entries := _current_entries()
	if _selected_idx < 0 or _selected_idx >= entries.size():
		return
	var updated := entries.duplicate()
	updated.insert(_selected_idx + 1, updated[_selected_idx])
	_selected_idx += 1
	_commit_entries(updated, "Duplicate cutscene cue")


func _delete_cue() -> void:
	var entries := _current_entries()
	if _selected_idx < 0 or _selected_idx >= entries.size():
		return
	var updated := entries.duplicate()
	updated.remove_at(_selected_idx)
	_selected_idx = mini(_selected_idx, updated.size() - 1)
	_commit_entries(updated, "Delete cutscene cue")


func _commit_entries(new_entries: PackedStringArray, action_name: String, merge_mode := UndoRedo.MERGE_DISABLE) -> void:
	if not is_instance_valid(_node) or _track == "":
		return
	var old_entries := _current_entries().duplicate()
	if _undo_redo != null:
		_undo_redo.create_action(action_name, merge_mode, _node)
		_undo_redo.add_do_property(_node, StringName(_track), new_entries)
		_undo_redo.add_undo_property(_node, StringName(_track), old_entries)
		_undo_redo.add_do_method(self, &"_refresh_cue_list")
		_undo_redo.add_undo_method(self, &"_refresh_cue_list")
		_undo_redo.commit_action()
	else:
		_node.set(_track, new_entries)
		_refresh_cue_list()


func _commit_node_property(node: Node, prop: StringName, new_value: Variant, label: String) -> void:
	if not is_instance_valid(node):
		return
	var old_value: Variant = node.get(prop)
	if old_value == new_value:
		return
	if _undo_redo != null:
		_undo_redo.create_action(label, UndoRedo.MERGE_DISABLE, node)
		_undo_redo.add_do_property(node, prop, new_value)
		_undo_redo.add_undo_property(node, prop, old_value)
		_undo_redo.commit_action()
	else:
		node.set(prop, new_value)


# ------------------------------------------------------------------ scene settings tab

func _rebuild_settings() -> void:
	for child in _settings_box.get_children():
		child.queue_free()
	if not is_instance_valid(_node):
		return
	if _node is StoryScene:
		var s := _node as StoryScene
		_add_setting_line("Mark ID", &"mark_id", String(s.mark_id), true)
		_add_setting_bool("Opening (starts from black)", &"opening", s.opening)
		_add_setting_bool("By Hand (triggered by script)", &"by_hand", s.by_hand)
		_add_setting_bool("Freeze Fighters", &"freeze", s.freeze)
		_add_setting_bool("Play After Mission Clear", &"after_clear", s.after_clear)
		_add_setting_bool("Any Pair (dynamic comm/pair lines)", &"any_pair", s.any_pair)
		var heroes := PackedStringArray(["", "renji", "sakura", "kuro", "volt"])
		_add_setting_combo("Needs Hero", &"needs_hero", String(s.needs_hero), heroes, true)
		_add_setting_line("Extra Mark", &"extra_mark", String(s.extra_mark), true)
		if _node is HubScene:
			var h := _node as HubScene
			_add_setting_line("After (Hub trigger)", &"after", String(h.after), true)
	elif _node is MemoryScene:
		var m := _node as MemoryScene
		_add_setting_line("Mark ID", &"mark_id", String(m.mark_id), true)
		var tracks := PackedStringArray([""])
		tracks.append_array(CutsceneCatalogue.list_music_tracks())
		_add_setting_combo("Music Track", &"music", String(m.music), tracks, true)
		var preview_row := HBoxContainer.new()
		var pbtn := Button.new()
		pbtn.text = "Preview Memory Music"
		pbtn.pressed.connect(func() -> void: _play_music_preview(String(m.music)))
		preview_row.add_child(pbtn)
		var sbtn := Button.new()
		sbtn.text = "Stop Audio"
		sbtn.pressed.connect(stop_audio)
		preview_row.add_child(sbtn)
		_settings_box.add_child(preview_row)
	else:
		var note := Label.new()
		note.text = "Use the Cue tab or Film Shot tab to edit this node."
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_settings_box.add_child(note)


func _add_setting_line(label_text: String, prop: StringName, val: String, as_string_name := false) -> void:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label_text + ":"
	lbl.custom_minimum_size = Vector2(130, 0)
	row.add_child(lbl)
	var edit := LineEdit.new()
	edit.size_flags_horizontal = SIZE_EXPAND_FILL
	edit.text = val
	edit.text_changed.connect(func(v: String) -> void:
		_commit_node_property(_node, prop, StringName(v) if as_string_name else v, "Edit %s.%s" % [_node.name, prop]))
	row.add_child(edit)
	_settings_box.add_child(row)


func _add_setting_bool(label_text: String, prop: StringName, val: bool) -> void:
	var cb := CheckBox.new()
	cb.text = label_text
	cb.button_pressed = val
	cb.toggled.connect(func(v: bool) -> void:
		_commit_node_property(_node, prop, v, "Toggle %s.%s" % [_node.name, prop]))
	_settings_box.add_child(cb)


func _add_setting_combo(label_text: String, prop: StringName, val: String, choices: PackedStringArray, as_string_name := false) -> void:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label_text + ":"
	lbl.custom_minimum_size = Vector2(130, 0)
	row.add_child(lbl)
	var opt := OptionButton.new()
	opt.size_flags_horizontal = SIZE_EXPAND_FILL
	var matched := 0
	for i in choices.size():
		opt.add_item("(none)" if choices[i] == "" else choices[i], i)
		if choices[i] == val:
			matched = i
	opt.select(matched)
	opt.item_selected.connect(func(sel: int) -> void:
		var chosen := choices[sel]
		_commit_node_property(_node, prop, StringName(chosen) if as_string_name else chosen, "Edit %s.%s" % [_node.name, prop]))
	row.add_child(opt)
	_settings_box.add_child(row)


# ------------------------------------------------------------------ audio preview

func _play_music_preview(track: String) -> void:
	if track == "":
		stop_audio()
		return
	var stream := CutsceneCatalogue.find_music_stream(StringName(track))
	if stream == null:
		push_warning("Cutscene Director: no audio file found for music track '%s'." % track)
		return
	_audio_player.stop()
	_audio_player.stream = stream
	_audio_player.play()


func _play_sfx_preview(event: String) -> void:
	if event == "":
		return
	var stream := CutsceneCatalogue.find_sfx_stream(StringName(event))
	if stream == null:
		push_warning("Cutscene Director: no audio file found for sound '%s'." % event)
		return
	_audio_player.stop()
	_audio_player.stream = stream
	_audio_player.play()
