@tool
extends VBoxContainer
## Music & SFX browser, live preview player, usage map, and file importer.

enum Mode { MUSIC, SFX }

const COLOR_OK := Color(0.45, 0.85, 0.55)
const COLOR_WARN := Color(1.0, 0.55, 0.35)
const COLOR_MUTED := Color(0.68, 0.68, 0.74)

var _mode := Mode.MUSIC
var _entries: Array[Dictionary] = []
var _filtered: Array[Dictionary] = []
var _usages := {}
var _current: Dictionary = {}

var _player: AudioStreamPlayer
var _mode_btns: Array[Button] = []
var _search_edit: LineEdit
var _list: ItemList
var _detail_lbl: Label
var _play_btn: Button
var _stop_btn: Button
var _import_btn: Button
var _status_lbl: Label
var _file_dialog: FileDialog


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_player = AudioStreamPlayer.new()
	add_child(_player)
	_build_ui()


func refresh() -> void:
	_usages = StudioData.find_music_usages()
	_entries = StudioData.list_music_tracks() if _mode == Mode.MUSIC else StudioData.list_sfx_events()
	_apply_filter()


func _build_ui() -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 6)
	add_child(bar)

	var labels := ["Music Tracks", "Sound Effects (SFX)"]
	for i in labels.size():
		var b := Button.new()
		b.text = labels[i]
		b.toggle_mode = true
		b.button_pressed = i == 0
		b.pressed.connect(_set_mode.bind(i))
		bar.add_child(b)
		_mode_btns.append(b)

	_search_edit = LineEdit.new()
	_search_edit.placeholder_text = "Filter tracks or sound events..."
	_search_edit.clear_button_enabled = true
	_search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_edit.text_changed.connect(func(_t: String) -> void: _apply_filter())
	bar.add_child(_search_edit)

	var ref_btn := Button.new()
	ref_btn.text = "Refresh"
	ref_btn.pressed.connect(refresh)
	bar.add_child(ref_btn)

	var split := HSplitContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.split_offset = 340
	add_child(split)

	_list = ItemList.new()
	_list.custom_minimum_size = Vector2(260, 0)
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.item_selected.connect(_on_selected)
	split.add_child(_list)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override(&"separation", 8)
	split.add_child(right)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override(&"separation", 6)
	right.add_child(actions)

	_play_btn = Button.new()
	_play_btn.text = "Play Preview"
	_play_btn.disabled = true
	_play_btn.pressed.connect(_on_play)
	actions.add_child(_play_btn)

	_stop_btn = Button.new()
	_stop_btn.text = "Stop"
	_stop_btn.pressed.connect(func() -> void: _player.stop())
	actions.add_child(_stop_btn)

	_import_btn = Button.new()
	_import_btn.text = "Replace / Import Audio File..."
	_import_btn.disabled = true
	_import_btn.pressed.connect(func() -> void: _file_dialog.popup_centered_ratio(0.6))
	actions.add_child(_import_btn)

	_detail_lbl = Label.new()
	_detail_lbl.text = "Select a music track or sound effect to preview it."
	_detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_detail_lbl)

	_status_lbl = Label.new()
	_status_lbl.add_theme_color_override(&"font_color", COLOR_MUTED)
	add_child(_status_lbl)

	_file_dialog = FileDialog.new()
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.filters = PackedStringArray(["*.ogg, *.wav, *.mp3 ; Audio files"])
	_file_dialog.file_selected.connect(_on_import_file)
	add_child(_file_dialog)


func _set_mode(m: int) -> void:
	_mode = m as Mode
	for i in _mode_btns.size():
		_mode_btns[i].button_pressed = i == m
	_player.stop()
	_current = {}
	_play_btn.disabled = true
	_import_btn.disabled = true
	refresh()


func _apply_filter() -> void:
	var q := _search_edit.text.strip_edges().to_lower()
	_filtered.clear()
	_list.clear()
	for e in _entries:
		var nm: String = e.name
		if q != "" and not nm.to_lower().contains(q):
			continue
		_filtered.append(e)
		var tag := ""
		if _mode == Mode.MUSIC:
			if e.exists:
				tag = " [OK]"
			elif e.borrowed_from != "":
				tag = " [borrows %s]" % e.borrowed_from
			else:
				tag = " [missing]"
		else:
			if e.path == "":
				tag = " [missing]"
			elif e.is_placeholder:
				tag = " [placeholder]"
			else:
				tag = " [custom]"
		_list.add_item(nm + tag)


func _on_selected(idx: int) -> void:
	if idx < 0 or idx >= _filtered.size():
		return
	_current = _filtered[idx]
	_play_btn.disabled = String(_current.path) == ""
	_import_btn.disabled = false
	if _mode == Mode.MUSIC:
		var used: Array = _usages.get(_current.name, [])
		var used_str := ", ".join(used) if not used.is_empty() else "(not referenced in scenes yet)"
		_detail_lbl.text = "Track: %s\nFile: %s\nUsed in: %s" % [
			_current.name,
			_current.path if _current.path != "" else "(none — drop an .ogg/.wav/.mp3 into assets/music/)",
			used_str,
		]
	else:
		_detail_lbl.text = "SFX Event: %s\nFile: %s\nVolume: %.1f dB   Pitch wobble: %.2f" % [
			_current.name,
			_current.path if _current.path != "" else "(missing)",
			float(_current.volume),
			float(_current.pitch),
		]


func _on_play() -> void:
	if _current.is_empty() or String(_current.path) == "":
		return
	var stream := ResourceLoader.load(_current.path, "", ResourceLoader.CACHE_MODE_IGNORE) as AudioStream
	if stream == null:
		_set_status("Could not load audio stream %s." % _current.path, true)
		return
	_player.stop()
	_player.stream = stream
	_player.play()
	_set_status("Playing %s." % _current.name, false)


func _on_import_file(src_path: String) -> void:
	if _current.is_empty():
		return
	var ext := src_path.get_extension().to_lower()
	if not (ext in ["ogg", "wav", "mp3"]):
		_set_status("Unsupported audio format: .%s" % ext, true)
		return
	var target_dir := Music.FOLDER if _mode == Mode.MUSIC else Sfx.DIR
	var dst_res := target_dir.path_join(String(_current.name) + "." + ext)
	var dst_abs := ProjectSettings.globalize_path(dst_res)
	var err := DirAccess.copy_absolute(src_path, dst_abs)
	if err != OK:
		_set_status("Copy failed (error %d)." % err, true)
		return
	EditorInterface.get_resource_filesystem().scan()
	refresh()
	_set_status("Imported %s." % dst_res, false)


func _set_status(msg: String, is_err: bool) -> void:
	_status_lbl.text = msg
	_status_lbl.add_theme_color_override(&"font_color", COLOR_WARN if is_err else COLOR_OK)
