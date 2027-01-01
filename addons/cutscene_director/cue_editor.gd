@tool
class_name CutsceneCueEditor
extends VBoxContainer
## Visual form for editing a single cutscene cue (dialogue or @ stage direction)
## with dropdowns populated from the project's real assets and live audio preview.

signal cue_changed(formatted: String)
signal preview_music_requested(track: String)
signal preview_sfx_requested(event: String)
signal stop_audio_requested

const KINDS := [
	["dialogue", "Dialogue Line"],
	["act", "Animation (@act)"],
	["cast", "Put Actor on Stage (@cast)"],
	["walk", "Walk / Run (@walk)"],
	["face", "Turn / Face (@face)"],
	["drop", "Drop In (@drop)"],
	["leap", "Leap Arc (@leap)"],
	["fly", "Fly Straight (@fly)"],
	["gone", "Leave Stage (@gone)"],
	["music", "Change Music (@music)"],
	["sound", "Play Sound (@sound)"],
	["camera", "Camera Move / Return (@camera)"],
	["follow", "Camera Follow Actor (@follow)"],
	["fade", "Fade In / Out (@fade)"],
	["wait", "Wait / Pause (@wait)"],
	["shake", "Screen Shake (@shake)"],
	["hero", "Place Hero (@hero)"],
	["hide", "Hide Hero (@hide)"],
	["clear", "Hide Nearby Enemies (@clear)"],
	["mark", "Set Story Mark (@mark)"],
	["join", "Hero Joins Party (@join)"],
	["cue", "Emit Script Cue (@cue)"],
	["film", "Play Film (@film)"],
]

var _cue := {}
var _actors_map := {}  # actor_name -> sheet_name
var _updating := false

var _kind_opt: OptionButton
var _cond_edit: LineEdit
var _form: VBoxContainer
var _raw_label: Label
var _warning_label: Label


func _init() -> void:
	size_flags_horizontal = SIZE_EXPAND_FILL
	size_flags_vertical = SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)

	var top := HBoxContainer.new()
	var kind_lbl := Label.new()
	kind_lbl.text = "Cue Type:"
	kind_lbl.custom_minimum_size = Vector2(92, 0)
	top.add_child(kind_lbl)
	_kind_opt = OptionButton.new()
	_kind_opt.size_flags_horizontal = SIZE_EXPAND_FILL
	for i in KINDS.size():
		_kind_opt.add_item(KINDS[i][1], i)
		_kind_opt.set_item_metadata(i, KINDS[i][0])
	_kind_opt.item_selected.connect(_on_kind_selected)
	top.add_child(_kind_opt)
	add_child(top)

	var cond_row := HBoxContainer.new()
	var cond_lbl := Label.new()
	cond_lbl.text = "Conditions:"
	cond_lbl.custom_minimum_size = Vector2(92, 0)
	cond_lbl.tooltip_text = "Optional space-separated flags, e.g. ?thirty_two or !volt_joined"
	cond_row.add_child(cond_lbl)
	_cond_edit = LineEdit.new()
	_cond_edit.size_flags_horizontal = SIZE_EXPAND_FILL
	_cond_edit.placeholder_text = "Optional: ?mark_done !other_mark"
	_cond_edit.text_changed.connect(_on_conditions_changed)
	cond_row.add_child(_cond_edit)
	add_child(cond_row)

	add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	_form = VBoxContainer.new()
	_form.size_flags_horizontal = SIZE_EXPAND_FILL
	_form.add_theme_constant_override("separation", 6)
	scroll.add_child(_form)

	_warning_label = Label.new()
	_warning_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_warning_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.3))
	_warning_label.visible = false
	add_child(_warning_label)

	var raw_box := PanelContainer.new()
	_raw_label = Label.new()
	_raw_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_raw_label.add_theme_color_override("font_color", Color(0.68, 0.7, 0.78))
	raw_box.add_child(_raw_label)
	add_child(raw_box)


## Loads a raw cue string into the editor form.
func set_cue(raw: String, actors_map: Dictionary, warning_text := "") -> void:
	_updating = true
	_actors_map = actors_map
	_cue = CutsceneModel.parse_entry(raw)
	_select_kind_in_dropdown()
	_cond_edit.text = " ".join(PackedStringArray(_cue.get("conditions", [])))
	_rebuild_form()
	_update_preview(warning_text)
	_updating = false


func clear_cue() -> void:
	_updating = true
	_cue = {}
	_clear_form()
	var empty := Label.new()
	empty.text = "Select a cue in the list to edit it, or add a new cue above."
	empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	empty.add_theme_color_override("font_color", Color(0.65, 0.65, 0.72))
	_form.add_child(empty)
	_cond_edit.text = ""
	_raw_label.text = ""
	_warning_label.visible = false
	_updating = false


func _select_kind_in_dropdown() -> void:
	var key := "dialogue" if _cue.get("kind") == "dialogue" else String(_cue.get("verb", ""))
	for i in _kind_opt.item_count:
		if String(_kind_opt.get_item_metadata(i)) == key:
			_kind_opt.select(i)
			return


func _on_kind_selected(index: int) -> void:
	if _updating:
		return
	var key := String(_kind_opt.get_item_metadata(index))
	var conds: Array = _cue.get("conditions", [])
	var first_actor := String(_actors_map.keys()[0]) if not _actors_map.is_empty() else "RENJI"
	_cue = CutsceneModel.make_default(key, first_actor)
	_cue["conditions"] = conds
	_updating = true
	_rebuild_form()
	_updating = false
	_emit_change()


func _on_conditions_changed(text: String) -> void:
	if _updating or _cue.is_empty():
		return
	var conds: Array[String] = []
	for part: String in text.split(" ", false):
		conds.append(part)
	_cue["conditions"] = conds
	_emit_change()


func _clear_form() -> void:
	for child in _form.get_children():
		child.queue_free()


func _rebuild_form() -> void:
	_clear_form()
	if _cue.is_empty():
		return
	match _cue.get("kind", "raw"):
		"dialogue":
			_build_dialogue_form()
		"direction":
			_build_direction_form()
		_:
			_add_text_field("Raw Entry", String(_cue.get("text", "")), func(v: String) -> void:
				_cue["text"] = v
				_emit_change())


# ------------------------------------------------------------------ dialogue form

func _build_dialogue_form() -> void:
	var speakers := CutsceneCatalogue.list_speakers()
	_add_combo_field("Speaker", String(_cue.get("speaker", "RENJI")), speakers, func(v: String) -> void:
		_cue["speaker"] = v.strip_edges().to_upper()
		_emit_change())

	_add_check_field("Comm Radio (COMM)", bool(_cue.get("comm", false)), func(v: bool) -> void:
		_cue["comm"] = v
		_emit_change())

	var text_lbl := Label.new()
	text_lbl.text = "Dialogue Text:"
	_form.add_child(text_lbl)

	var edit := TextEdit.new()
	edit.text = String(_cue.get("text", ""))
	edit.custom_minimum_size = Vector2(0, 72)
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_form.add_child(edit)

	var fit_lbl := Label.new()
	_form.add_child(fit_lbl)
	_update_fit_label(fit_lbl)

	edit.text_changed.connect(func() -> void:
		if _updating:
			return
		_cue["text"] = edit.text.replace("\n", " ")
		_update_fit_label(fit_lbl)
		_emit_change())

	# Crew fallback / alternative variants (| and ||).
	_form.add_child(HSeparator.new())
	var fb_head := HBoxContainer.new()
	var fb_title := Label.new()
	fb_title.text = "Crew Fallbacks / Variants"
	fb_title.size_flags_horizontal = SIZE_EXPAND_FILL
	fb_head.add_child(fb_title)
	var add_fb := Button.new()
	add_fb.text = "+ Fallback (|)"
	add_fb.pressed.connect(func() -> void:
		_cue["fallbacks"].append({"sep": " | ", "speaker": "RENJI", "comm": false, "text": "..."})
		_emit_change()
		_updating = true
		_rebuild_form()
		_updating = false)
	fb_head.add_child(add_fb)
	var add_pair := Button.new()
	add_pair.text = "+ Pair Option (||)"
	add_pair.pressed.connect(func() -> void:
		_cue["fallbacks"].append({"sep": " || ", "speaker": "SAKURA", "comm": false, "text": "..."})
		_emit_change()
		_updating = true
		_rebuild_form()
		_updating = false)
	fb_head.add_child(add_pair)
	_form.add_child(fb_head)

	var fallbacks: Array = _cue.get("fallbacks", [])
	for idx in fallbacks.size():
		_build_fallback_card(idx, speakers)


func _build_fallback_card(idx: int, speakers: PackedStringArray) -> void:
	var fb: Dictionary = _cue["fallbacks"][idx]
	var panel := PanelContainer.new()
	var box := VBoxContainer.new()
	panel.add_child(box)

	var top := HBoxContainer.new()
	var sep_opt := OptionButton.new()
	sep_opt.add_item("Fallback if speaker absent ( | )", 0)
	sep_opt.add_item("Whoever is in pair ( || )", 1)
	sep_opt.select(1 if String(fb.get("sep", " | ")) == " || " else 0)
	sep_opt.item_selected.connect(func(sel: int) -> void:
		fb["sep"] = " || " if sel == 1 else " | "
		_emit_change())
	top.add_child(sep_opt)

	var rm := Button.new()
	rm.text = "Remove"
	rm.pressed.connect(func() -> void:
		_cue["fallbacks"].remove_at(idx)
		_emit_change()
		_updating = true
		_rebuild_form()
		_updating = false)
	top.add_child(rm)
	box.add_child(top)

	var sp_row := _make_combo_row("Speaker", String(fb.get("speaker", "RENJI")), speakers, func(v: String) -> void:
		fb["speaker"] = v.strip_edges().to_upper()
		_emit_change())
	box.add_child(sp_row)

	var comm_cb := CheckBox.new()
	comm_cb.text = "Comm Radio (COMM)"
	comm_cb.button_pressed = bool(fb.get("comm", false))
	comm_cb.toggled.connect(func(v: bool) -> void:
		fb["comm"] = v
		_emit_change())
	box.add_child(comm_cb)

	var line_edit := LineEdit.new()
	line_edit.text = String(fb.get("text", ""))
	line_edit.text_changed.connect(func(v: String) -> void:
		fb["text"] = v
		_emit_change())
	box.add_child(line_edit)
	_form.add_child(panel)


func _update_fit_label(lbl: Label) -> void:
	var formatted := CutsceneModel.format_entry(_cue)
	var body := CutsceneModel.bare(formatted)
	var first := body.replace(" || ", " | ").get_slice(" | ", 0)
	var fits := CutsceneModel.fits_caption(first)
	lbl.text = "Fits caption box (%d chars)" % String(_cue.get("text", "")).length() if fits \
		else "Too long for caption box (%d chars — shorten slightly)" % String(_cue.get("text", "")).length()
	lbl.add_theme_color_override("font_color", Color(0.55, 0.9, 0.62) if fits else Color(1.0, 0.45, 0.4))


# ------------------------------------------------------------------ direction forms

func _build_direction_form() -> void:
	var verb := String(_cue.get("verb", ""))
	var actor_names := _actor_choices()

	if verb in CutsceneModel.MEANWHILE_VERBS:
		_add_check_field("Run meanwhile (+) without waiting", bool(_cue.get("meanwhile", false)), func(v: bool) -> void:
			_cue["meanwhile"] = v
			_emit_change())

	match verb:
		"cast":
			var sheets := CutsceneCatalogue.list_sheets()
			_add_combo_field("Actor Name", String(_cue.get("actor", "RENJI")), CutsceneCatalogue.list_speakers(), func(v: String) -> void:
				_cue["actor"] = v.strip_edges().to_upper()
				_emit_change())
			_add_combo_field("Character Sheet", String(_cue.get("sheet", "renji")), sheets, func(v: String) -> void:
				_cue["sheet"] = v.strip_edges()
				_emit_change()
				_updating = true
				_rebuild_form()
				_updating = false)
			_add_number_field("X Offset (px)", float(_cue.get("x", 0.0)), -4000.0, 4000.0, 4.0, func(v: float) -> void:
				_cue["x"] = v
				_emit_change())
			_add_number_field("Y Offset (px)", float(_cue.get("y", 0.0)), -2000.0, 2000.0, 4.0, func(v: float) -> void:
				_cue["y"] = v
				_cue["has_y"] = not is_zero_approx(v)
				_emit_change())
			var anims := CutsceneCatalogue.animations_for_sheet(String(_cue.get("sheet", "")))
			_add_combo_field("Start Animation", String(_cue.get("anim", "")), anims, func(v: String) -> void:
				_cue["anim"] = v.strip_edges()
				_emit_change())
			_add_check_field("Face Left", bool(_cue.get("left", false)), func(v: bool) -> void:
				_cue["left"] = v
				_emit_change())

		"act":
			_add_combo_field("Actor", String(_cue.get("actor", "RENJI")), actor_names, func(v: String) -> void:
				_cue["actor"] = v.strip_edges().to_upper()
				_emit_change()
				_updating = true
				_rebuild_form()
				_updating = false)
			var sheet := _sheet_for_actor(String(_cue.get("actor", "")))
			var anims := CutsceneCatalogue.animations_for_sheet(sheet)
			_add_combo_field("Animation", String(_cue.get("anim", "idle")), anims, func(v: String) -> void:
				_cue["anim"] = v.strip_edges()
				_emit_change())
			if sheet != "":
				var hint := Label.new()
				hint.text = "Sheet '%s' — %d animations available" % [sheet, anims.size()]
				hint.add_theme_color_override("font_color", Color(0.62, 0.72, 0.85))
				_form.add_child(hint)

		"walk":
			_add_combo_field("Actor", String(_cue.get("actor", "RENJI")), actor_names, func(v: String) -> void:
				_cue["actor"] = v.strip_edges().to_upper()
				_emit_change())
			_add_number_field("Target X (px)", float(_cue.get("x", 0.0)), -4000.0, 4000.0, 4.0, func(v: float) -> void:
				_cue["x"] = v
				_emit_change())
			_add_number_field("Speed (px/s)", float(_cue.get("speed", StoryScene.WALK_SPEED)), 10.0, 600.0, 5.0, func(v: float) -> void:
				_cue["speed"] = v
				_cue["has_speed"] = true
				_emit_change())

		"face":
			_add_combo_field("Actor", String(_cue.get("actor", "RENJI")), actor_names, func(v: String) -> void:
				_cue["actor"] = v.strip_edges().to_upper()
				_emit_change())
			_add_check_field("Face Left", bool(_cue.get("left", false)), func(v: bool) -> void:
				_cue["left"] = v
				_emit_change())

		"drop":
			_add_combo_field("Actor", String(_cue.get("actor", "RENJI")), actor_names, func(v: String) -> void:
				_cue["actor"] = v.strip_edges().to_upper()
				_emit_change())
			_add_number_field("Landing X (px)", float(_cue.get("x", 0.0)), -4000.0, 4000.0, 4.0, func(v: float) -> void:
				_cue["x"] = v
				_emit_change())
			_add_number_field("Landing Y (px)", float(_cue.get("y", 0.0)), -2000.0, 2000.0, 4.0, func(v: float) -> void:
				_cue["y"] = v
				_cue["has_y"] = not is_zero_approx(v)
				_emit_change())

		"leap", "fly":
			_add_combo_field("Actor", String(_cue.get("actor", "RENJI")), actor_names, func(v: String) -> void:
				_cue["actor"] = v.strip_edges().to_upper()
				_emit_change())
			_add_number_field("Target X (px)", float(_cue.get("x", 0.0)), -4000.0, 4000.0, 4.0, func(v: float) -> void:
				_cue["x"] = v
				_emit_change())
			_add_number_field("Target Y (px)", float(_cue.get("y", 0.0)), -2000.0, 2000.0, 4.0, func(v: float) -> void:
				_cue["y"] = v
				_emit_change())
			_add_number_field("Duration (s)", float(_cue.get("seconds", 0.8)), 0.05, 20.0, 0.05, func(v: float) -> void:
				_cue["seconds"] = v
				_emit_change())

		"gone", "follow":
			_add_combo_field("Actor", String(_cue.get("actor", "RENJI")), actor_names, func(v: String) -> void:
				_cue["actor"] = v.strip_edges().to_upper()
				_emit_change())

		"music":
			var tracks := CutsceneCatalogue.list_music_tracks()
			_add_combo_field("Music Track", String(_cue.get("track", "")), tracks, func(v: String) -> void:
				_cue["track"] = v.strip_edges()
				_emit_change())
			_add_audio_preview_buttons(true)

		"sound":
			var events := CutsceneCatalogue.list_sfx_events()
			_add_combo_field("Sound Effect", String(_cue.get("event", "")), events, func(v: String) -> void:
				_cue["event"] = v.strip_edges()
				_emit_change())
			_add_audio_preview_buttons(false)

		"camera":
			var mode_row := HBoxContainer.new()
			var lbl := Label.new()
			lbl.text = "Camera Mode:"
			lbl.custom_minimum_size = Vector2(115, 0)
			mode_row.add_child(lbl)
			var opt := OptionButton.new()
			opt.size_flags_horizontal = SIZE_EXPAND_FILL
			opt.add_item("Pan / Cut to Offset", 0)
			opt.add_item("Return to Hero", 1)
			opt.select(1 if String(_cue.get("mode", "pan")) == "hero" else 0)
			opt.item_selected.connect(func(sel: int) -> void:
				_cue["mode"] = "hero" if sel == 1 else "pan"
				_emit_change()
				_updating = true
				_rebuild_form()
				_updating = false)
			mode_row.add_child(opt)
			_form.add_child(mode_row)
			if String(_cue.get("mode", "pan")) != "hero":
				_add_number_field("Offset X (px)", float(_cue.get("x", 0.0)), -5000.0, 5000.0, 8.0, func(v: float) -> void:
					_cue["x"] = v
					_emit_change())
				_add_number_field("Offset Y (px)", float(_cue.get("y", 0.0)), -3000.0, 3000.0, 8.0, func(v: float) -> void:
					_cue["y"] = v
					_emit_change())
				_add_number_field("Duration (0 = cut)", float(_cue.get("seconds", 0.0)), 0.0, 30.0, 0.1, func(v: float) -> void:
					_cue["seconds"] = v
					_emit_change())

		"fade":
			var row := HBoxContainer.new()
			var lbl := Label.new()
			lbl.text = "Fade Direction:"
			lbl.custom_minimum_size = Vector2(115, 0)
			row.add_child(lbl)
			var opt := OptionButton.new()
			opt.size_flags_horizontal = SIZE_EXPAND_FILL
			opt.add_item("Fade In (from black)", 0)
			opt.add_item("Fade Out (to black)", 1)
			opt.select(1 if String(_cue.get("mode", "in")) == "out" else 0)
			opt.item_selected.connect(func(sel: int) -> void:
				_cue["mode"] = "out" if sel == 1 else "in"
				_emit_change())
			row.add_child(opt)
			_form.add_child(row)
			_add_number_field("Duration (s)", float(_cue.get("seconds", 0.5)), 0.0, 15.0, 0.1, func(v: float) -> void:
				_cue["seconds"] = v
				_cue["has_seconds"] = true
				_emit_change())

		"wait":
			_add_number_field("Wait Seconds", float(_cue.get("seconds", 1.0)), 0.05, 30.0, 0.05, func(v: float) -> void:
				_cue["seconds"] = v
				_emit_change())

		"shake":
			_add_number_field("Strength", float(_cue.get("strength", 2.0)), 0.1, 20.0, 0.5, func(v: float) -> void:
				_cue["strength"] = v
				_emit_change())
			_add_number_field("Duration (s)", float(_cue.get("seconds", 0.3)), 0.05, 10.0, 0.05, func(v: float) -> void:
				_cue["seconds"] = v
				_emit_change())

		"hero":
			_add_number_field("Hero X (px)", float(_cue.get("x", 0.0)), -4000.0, 4000.0, 4.0, func(v: float) -> void:
				_cue["x"] = v
				_emit_change())
			_add_check_field("Face Left", bool(_cue.get("left", false)), func(v: bool) -> void:
				_cue["left"] = v
				_emit_change())

		"hide":
			_add_text_field("Target", String(_cue.get("target", "hero")), func(v: String) -> void:
				_cue["target"] = v.strip_edges()
				_emit_change())

		"clear":
			_add_number_field("Radius (px)", float(_cue.get("distance", 700.0)), 50.0, 5000.0, 50.0, func(v: float) -> void:
				_cue["distance"] = v
				_cue["has_distance"] = true
				_emit_change())

		"mark":
			_add_text_field("Mark ID", String(_cue.get("id", "")), func(v: String) -> void:
				_cue["id"] = v.strip_edges()
				_emit_change())

		"join":
			_add_combo_field("Hero ID", String(_cue.get("hero", "sakura")), PackedStringArray(CutsceneModel.HERO_IDS), func(v: String) -> void:
				_cue["hero"] = v.strip_edges().to_lower()
				_emit_change())

		"cue":
			_add_text_field("Cue Name", String(_cue.get("name", "")), func(v: String) -> void:
				_cue["name"] = v.strip_edges()
				_emit_change())

		"film":
			var films := CutsceneCatalogue.list_films()
			_add_combo_field("Film Scene", String(_cue.get("name", "")), films, func(v: String) -> void:
				_cue["name"] = v.strip_edges()
				_emit_change())

		_:
			var args_str := " ".join(_cue.get("args", PackedStringArray()))
			_add_text_field("Arguments", args_str, func(v: String) -> void:
				_cue["args"] = v.split(" ", false)
				_emit_change())


func _add_audio_preview_buttons(is_music: bool) -> void:
	var row := HBoxContainer.new()
	var play_btn := Button.new()
	play_btn.text = "Preview Music" if is_music else "Preview Sound"
	play_btn.pressed.connect(func() -> void:
		if is_music:
			preview_music_requested.emit(String(_cue.get("track", "")))
		else:
			preview_sfx_requested.emit(String(_cue.get("event", ""))))
	row.add_child(play_btn)
	var stop_btn := Button.new()
	stop_btn.text = "Stop Audio"
	stop_btn.pressed.connect(func() -> void: stop_audio_requested.emit())
	row.add_child(stop_btn)
	_form.add_child(row)


# ------------------------------------------------------------------ form helpers

func _actor_choices() -> PackedStringArray:
	var seen := {}
	var out := PackedStringArray()
	for name: Variant in _actors_map.keys():
		var s := String(name)
		if not seen.has(s):
			seen[s] = true
			out.append(s)
	for sp: String in CutsceneCatalogue.list_speakers():
		if not seen.has(sp):
			seen[sp] = true
			out.append(sp)
	return out


func _sheet_for_actor(actor_name: String) -> String:
	var sheet := String(_actors_map.get(actor_name, ""))
	if sheet != "":
		return sheet
	# Fallback to StoryCaption.SHEETS or lower-cased actor name (useful for HubScene NPCs).
	if CutsceneModel.CAPTION_SCRIPT.SHEETS.has(actor_name):
		return String(CutsceneModel.CAPTION_SCRIPT.SHEETS[actor_name]).get_file()
	if StoryScene.sheet_path(actor_name.to_lower()) != "":
		return actor_name.to_lower()
	return ""


func _add_text_field(label_text: String, value: String, on_change: Callable) -> void:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label_text + ":"
	lbl.custom_minimum_size = Vector2(115, 0)
	row.add_child(lbl)
	var edit := LineEdit.new()
	edit.size_flags_horizontal = SIZE_EXPAND_FILL
	edit.text = value
	edit.text_changed.connect(func(v: String) -> void:
		if not _updating:
			on_change.call(v))
	row.add_child(edit)
	_form.add_child(row)


func _add_combo_field(label_text: String, value: String, choices: PackedStringArray, on_change: Callable) -> void:
	_form.add_child(_make_combo_row(label_text, value, choices, on_change))


func _make_combo_row(label_text: String, value: String, choices: PackedStringArray, on_change: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label_text + ":"
	lbl.custom_minimum_size = Vector2(115, 0)
	row.add_child(lbl)

	var opt := OptionButton.new()
	opt.size_flags_horizontal = SIZE_EXPAND_FILL
	opt.clip_text = true
	var matched := -1
	for i in choices.size():
		opt.add_item(choices[i], i)
		if choices[i] == value:
			matched = i
	if matched < 0 and value != "":
		opt.add_item(value, choices.size())
		matched = choices.size()
	if matched >= 0:
		opt.select(matched)

	var edit := LineEdit.new()
	edit.custom_minimum_size = Vector2(110, 0)
	edit.text = value
	edit.placeholder_text = "Custom..."

	opt.item_selected.connect(func(idx: int) -> void:
		if _updating:
			return
		var chosen := opt.get_item_text(idx)
		edit.text = chosen
		on_change.call(chosen))

	edit.text_changed.connect(func(v: String) -> void:
		if not _updating:
			on_change.call(v))

	row.add_child(opt)
	row.add_child(edit)
	return row


func _add_number_field(label_text: String, value: float, min_v: float, max_v: float, step: float, on_change: Callable) -> void:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label_text + ":"
	lbl.custom_minimum_size = Vector2(115, 0)
	row.add_child(lbl)
	var spin := SpinBox.new()
	spin.size_flags_horizontal = SIZE_EXPAND_FILL
	spin.min_value = min_v
	spin.max_value = max_v
	spin.step = step
	spin.value = value
	spin.value_changed.connect(func(v: float) -> void:
		if not _updating:
			on_change.call(v))
	row.add_child(spin)
	_form.add_child(row)


func _add_check_field(label_text: String, value: bool, on_change: Callable) -> void:
	var cb := CheckBox.new()
	cb.text = label_text
	cb.button_pressed = value
	cb.toggled.connect(func(v: bool) -> void:
		if not _updating:
			on_change.call(v))
	_form.add_child(cb)


func _emit_change() -> void:
	var formatted := CutsceneModel.format_entry(_cue)
	_update_preview("")
	cue_changed.emit(formatted)


func _update_preview(warning_text: String) -> void:
	_raw_label.text = "Saved as:  " + CutsceneModel.format_entry(_cue) if not _cue.is_empty() else ""
	_warning_label.text = warning_text
	_warning_label.visible = warning_text != ""
