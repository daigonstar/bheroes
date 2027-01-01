@tool
class_name CutsceneFilmShotEditor
extends ScrollContainer
## Visual inspector for a FilmShot inside a StoryFilm (e.g. scenes/story/prologue.tscn).
## Lets the director edit title, music, sound effects, look toggles, camera pan
## and 3D people (with sheet & animation dropdowns) without touching raw strings.

signal property_edit_requested(node: Node, prop: StringName, new_value: Variant, label: String)
signal preview_music_requested(track: String)
signal preview_sfx_requested(event: String)
signal stop_audio_requested

var _shot: FilmShot
var _updating := false
var _box: VBoxContainer


func _init() -> void:
	size_flags_horizontal = SIZE_EXPAND_FILL
	size_flags_vertical = SIZE_EXPAND_FILL
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 8)
	add_child(_box)


func set_shot(shot: FilmShot) -> void:
	_shot = shot
	_rebuild()


func _rebuild() -> void:
	_updating = true
	for child in _box.get_children():
		child.queue_free()
	if _shot == null:
		_updating = false
		return

	_add_header("Titles & Timing")
	_add_line_prop("Title", &"title", _shot.title)
	_add_line_prop("Status", &"status", _shot.status)
	_add_num_prop("Min Hold (s)", &"hold", _shot.hold, 0.0, 60.0, 0.1)
	_add_num_prop("Fade In (s)", &"fade_in", _shot.fade_in, 0.0, 10.0, 0.1)

	_add_header("Music & Sound")
	_add_combo_prop("Music Track", &"music", String(_shot.music), CutsceneCatalogue.list_music_tracks(), true)
	_add_bool_prop("Silence Music", &"silence", _shot.silence)
	_add_combo_prop("Start Sound", &"sound", String(_shot.sound), CutsceneCatalogue.list_sfx_events(), false)

	var audio_row := HBoxContainer.new()
	var pm := Button.new()
	pm.text = "Preview Music"
	pm.pressed.connect(func() -> void: preview_music_requested.emit(String(_shot.music)))
	audio_row.add_child(pm)
	var ps := Button.new()
	ps.text = "Preview Sound"
	ps.pressed.connect(func() -> void: preview_sfx_requested.emit(String(_shot.sound)))
	audio_row.add_child(ps)
	var st := Button.new()
	st.text = "Stop Audio"
	st.pressed.connect(func() -> void: stop_audio_requested.emit())
	audio_row.add_child(st)
	_box.add_child(audio_row)

	_add_header("Look & Atmosphere")
	_add_bool_prop("Static Cut", &"static_cut", _shot.static_cut)
	_add_bool_prop("Street Camera Scanlines", &"street_camera", _shot.street_camera)
	_add_bool_prop("Rain", &"rain", _shot.rain)

	_add_header("Camera Pan (metres)")
	_add_vec3_prop("From", &"from", _shot.from)
	_add_vec3_prop("Look From", &"look_from", _shot.look_from)
	_add_vec3_prop("To", &"to", _shot.to)
	_add_vec3_prop("Look To", &"look_to", _shot.look_to)
	_add_num_prop("FOV", &"field_of_view", _shot.field_of_view, 15.0, 120.0, 1.0)
	_add_num_prop("Move Seconds", &"seconds", _shot.seconds, 0.1, 60.0, 0.5)

	_add_header("People in 3D Shot")
	var add_person := Button.new()
	add_person.text = "+ Add Person to Shot"
	add_person.pressed.connect(_on_add_person)
	_box.add_child(add_person)

	var sheets := CutsceneCatalogue.list_sheets()
	for i in _shot.people.size():
		_build_person_card(i, sheets)

	_updating = false


func _build_person_card(idx: int, sheets: PackedStringArray) -> void:
	var person := CutsceneModel.parse_film_person(_shot.people[idx])
	var panel := PanelContainer.new()
	var col := VBoxContainer.new()
	panel.add_child(col)

	var head := HBoxContainer.new()
	var title := Label.new()
	title.text = "Person #%d" % (idx + 1)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(title)
	var rm := Button.new()
	rm.text = "Remove"
	rm.pressed.connect(func() -> void:
		var arr := _shot.people.duplicate()
		arr.remove_at(idx)
		property_edit_requested.emit(_shot, &"people", arr, "Remove person from %s" % _shot.name)
		_rebuild())
	head.add_child(rm)
	col.add_child(head)

	var commit := func() -> void:
		var arr := _shot.people.duplicate()
		arr[idx] = CutsceneModel.format_film_person(person)
		property_edit_requested.emit(_shot, &"people", arr, "Edit person in %s" % _shot.name)

	var sheet_opt := OptionButton.new()
	var matched_s := -1
	for s_i in sheets.size():
		sheet_opt.add_item(sheets[s_i], s_i)
		if sheets[s_i] == person.sheet:
			matched_s = s_i
	if matched_s >= 0:
		sheet_opt.select(matched_s)
	sheet_opt.item_selected.connect(func(sel: int) -> void:
		person["sheet"] = sheet_opt.get_item_text(sel)
		commit.call()
		_rebuild())
	col.add_child(_labelled("Sheet", sheet_opt))

	var anims := CutsceneCatalogue.animations_for_sheet(String(person.sheet))
	var anim_opt := OptionButton.new()
	var matched_a := -1
	for a_i in anims.size():
		anim_opt.add_item(anims[a_i], a_i)
		if anims[a_i] == person.anim:
			matched_a = a_i
	if matched_a >= 0:
		anim_opt.select(matched_a)
	anim_opt.item_selected.connect(func(sel: int) -> void:
		person["anim"] = anim_opt.get_item_text(sel)
		commit.call())
	col.add_child(_labelled("Animation", anim_opt))

	var pos_row := HBoxContainer.new()
	for axis: String in ["x", "y", "z"]:
		var spin := SpinBox.new()
		spin.prefix = axis.to_upper() + " "
		spin.min_value = -500.0
		spin.max_value = 500.0
		spin.step = 0.25
		spin.size_flags_horizontal = SIZE_EXPAND_FILL
		spin.value = float(person[axis])
		spin.value_changed.connect(func(v: float) -> void:
			if not _updating:
				person[axis] = v
				commit.call())
		pos_row.add_child(spin)
	col.add_child(pos_row)

	var left_cb := CheckBox.new()
	left_cb.text = "Face Left"
	left_cb.button_pressed = bool(person.left)
	left_cb.toggled.connect(func(v: bool) -> void:
		if not _updating:
			person["left"] = v
			commit.call())
	col.add_child(left_cb)
	_box.add_child(panel)


func _on_add_person() -> void:
	if _shot == null:
		return
	var arr := _shot.people.duplicate()
	arr.append("renji idle 0 0 0")
	property_edit_requested.emit(_shot, &"people", arr, "Add person to %s" % _shot.name)
	_rebuild()


func _add_header(text: String) -> void:
	_box.add_child(HSeparator.new())
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.55))
	_box.add_child(lbl)


func _labelled(text: String, ctrl: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = text + ":"
	lbl.custom_minimum_size = Vector2(105, 0)
	row.add_child(lbl)
	ctrl.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(ctrl)
	return row


func _add_line_prop(label_text: String, prop: StringName, val: String) -> void:
	var edit := LineEdit.new()
	edit.text = val
	edit.text_changed.connect(func(v: String) -> void:
		if not _updating and _shot:
			property_edit_requested.emit(_shot, prop, v, "Edit %s.%s" % [_shot.name, prop]))
	_box.add_child(_labelled(label_text, edit))


func _add_num_prop(label_text: String, prop: StringName, val: float, min_v: float, max_v: float, step: float) -> void:
	var spin := SpinBox.new()
	spin.min_value = min_v
	spin.max_value = max_v
	spin.step = step
	spin.value = val
	spin.value_changed.connect(func(v: float) -> void:
		if not _updating and _shot:
			property_edit_requested.emit(_shot, prop, v, "Edit %s.%s" % [_shot.name, prop]))
	_box.add_child(_labelled(label_text, spin))


func _add_bool_prop(label_text: String, prop: StringName, val: bool) -> void:
	var cb := CheckBox.new()
	cb.text = label_text
	cb.button_pressed = val
	cb.toggled.connect(func(v: bool) -> void:
		if not _updating and _shot:
			property_edit_requested.emit(_shot, prop, v, "Toggle %s.%s" % [_shot.name, prop]))
	_box.add_child(cb)


func _add_combo_prop(label_text: String, prop: StringName, val: String, choices: PackedStringArray, _is_music: bool) -> void:
	var opt := OptionButton.new()
	opt.add_item("(none / keep current)", 0)
	var matched := 0
	for i in choices.size():
		opt.add_item(choices[i], i + 1)
		if choices[i] == val:
			matched = i + 1
	if matched == 0 and val != "":
		opt.add_item(val, choices.size() + 1)
		matched = choices.size() + 1
	opt.select(matched)
	opt.item_selected.connect(func(sel: int) -> void:
		if not _updating and _shot:
			var chosen := "" if sel == 0 else opt.get_item_text(sel)
			property_edit_requested.emit(_shot, prop, StringName(chosen), "Edit %s.%s" % [_shot.name, prop]))
	_box.add_child(_labelled(label_text, opt))


func _add_vec3_prop(label_text: String, prop: StringName, val: Vector3) -> void:
	var row := HBoxContainer.new()
	var current := val
	for axis_i in 3:
		var spin := SpinBox.new()
		spin.prefix = ["X ", "Y ", "Z "][axis_i]
		spin.min_value = -500.0
		spin.max_value = 500.0
		spin.step = 0.25
		spin.size_flags_horizontal = SIZE_EXPAND_FILL
		spin.value = current[axis_i]
		spin.value_changed.connect(func(v: float) -> void:
			if not _updating and _shot:
				var next: Vector3 = _shot.get(prop)
				next[axis_i] = v
				property_edit_requested.emit(_shot, prop, next, "Edit %s.%s" % [_shot.name, prop]))
		row.add_child(spin)
	_box.add_child(_labelled(label_text, row))
