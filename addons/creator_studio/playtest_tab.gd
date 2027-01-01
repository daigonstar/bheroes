@tool
extends VBoxContainer
## "Play From Here" Story Tester: pick any stage/area/bunker, choose heroes,
## level, credits, cleared missions, finished quests and marks, then click Play.

const COLOR_OK := Color(0.45, 0.85, 0.55)
const COLOR_WARN := Color(1.0, 0.5, 0.35)
const COLOR_MUTED := Color(0.68, 0.68, 0.74)

var _scene_opt: OptionButton
var _hero_checks := {}
var _lead_opt: OptionButton
var _partner_opt: OptionButton
var _level_spin: SpinBox
var _credits_spin: SpinBox
var _mission_checks := {}
var _quest_checks := {}
var _marks_edit: LineEdit
var _status_lbl: Label
var _missions_box: GridContainer
var _quests_box: GridContainer


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build_ui()


func refresh() -> void:
	_scene_opt.clear()
	var scenes := StudioData.list_playable_scenes()
	for s in scenes:
		_scene_opt.add_item(s.trim_prefix("res://scenes/"))
		_scene_opt.set_item_metadata(_scene_opt.item_count - 1, s)

	for c in _missions_box.get_children():
		c.queue_free()
	_mission_checks.clear()
	for wid in StudioData.list_ward_ids():
		var chk := CheckBox.new()
		chk.text = String(wid)
		_missions_box.add_child(chk)
		_mission_checks[wid] = chk

	for c in _quests_box.get_children():
		c.queue_free()
	_quest_checks.clear()
	for q_entry in StudioData.list_quests():
		var q := q_entry.resource as QuestData
		if q == null or q.id == &"":
			continue
		var chk := CheckBox.new()
		chk.text = q.title if q.title != "" else String(q.id)
		_quests_box.add_child(chk)
		_quest_checks[q.id] = chk


func _build_ui() -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)

	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override(&"separation", 8)
	scroll.add_child(box)

	var intro := Label.new()
	intro.text = "Launch straight into any scene with a custom story state. Your real save files are never touched."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_color_override(&"font_color", COLOR_MUTED)
	box.add_child(intro)

	# Scene picker + Play button
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 6)
	var slbl := Label.new()
	slbl.text = "Start Scene"
	slbl.custom_minimum_size = Vector2(120, 0)
	top.add_child(slbl)
	_scene_opt = OptionButton.new()
	_scene_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_scene_opt)
	var play_btn := Button.new()
	play_btn.text = "Play From Here"
	play_btn.pressed.connect(_on_play)
	top.add_child(play_btn)
	box.add_child(top)

	# Presets
	var presets := HBoxContainer.new()
	presets.add_theme_constant_override(&"separation", 6)
	var plbl := Label.new()
	plbl.text = "Quick Presets:"
	plbl.custom_minimum_size = Vector2(120, 0)
	presets.add_child(plbl)
	for preset_name: String in ["Fresh Start", "Mid-Game (All 4 Heroes)", "Late-Game (Demo End)"]:
		var pb := Button.new()
		pb.text = preset_name
		pb.pressed.connect(_apply_preset.bind(preset_name))
		presets.add_child(pb)
	box.add_child(presets)

	# Heroes
	var h_row := HBoxContainer.new()
	h_row.add_theme_constant_override(&"separation", 10)
	var hlbl := Label.new()
	hlbl.text = "Unlocked Heroes"
	hlbl.custom_minimum_size = Vector2(120, 0)
	h_row.add_child(hlbl)
	for hid: StringName in [&"renji", &"sakura", &"kuro", &"volt"]:
		var chk := CheckBox.new()
		chk.text = String(hid).capitalize()
		chk.button_pressed = hid == &"renji"
		h_row.add_child(chk)
		_hero_checks[hid] = chk
	box.add_child(h_row)

	# Pair + Level + Credits
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override(&"separation", 8)
	var llbl := Label.new()
	llbl.text = "Lead"
	stats.add_child(llbl)
	_lead_opt = OptionButton.new()
	for hid: StringName in [&"renji", &"sakura", &"kuro", &"volt"]:
		_lead_opt.add_item(String(hid).capitalize())
		_lead_opt.set_item_metadata(_lead_opt.item_count - 1, hid)
	stats.add_child(_lead_opt)

	var ptlbl := Label.new()
	ptlbl.text = "Partner"
	stats.add_child(ptlbl)
	_partner_opt = OptionButton.new()
	_partner_opt.add_item("(Solo)")
	_partner_opt.set_item_metadata(0, &"")
	for hid: StringName in [&"renji", &"sakura", &"kuro", &"volt"]:
		_partner_opt.add_item(String(hid).capitalize())
		_partner_opt.set_item_metadata(_partner_opt.item_count - 1, hid)
	stats.add_child(_partner_opt)

	var lvl_lbl := Label.new()
	lvl_lbl.text = "Level"
	stats.add_child(lvl_lbl)
	_level_spin = SpinBox.new()
	_level_spin.min_value = 1
	_level_spin.max_value = 40
	_level_spin.value = 1
	stats.add_child(_level_spin)

	var cr_lbl := Label.new()
	cr_lbl.text = "Credits"
	stats.add_child(cr_lbl)
	_credits_spin = SpinBox.new()
	_credits_spin.min_value = 0
	_credits_spin.max_value = 99999
	_credits_spin.step = 50
	_credits_spin.value = 500
	stats.add_child(_credits_spin)
	box.add_child(stats)

	# Extra marks
	var m_row := HBoxContainer.new()
	var mklbl := Label.new()
	mklbl.text = "Extra Marks"
	mklbl.custom_minimum_size = Vector2(120, 0)
	m_row.add_child(mklbl)
	_marks_edit = LineEdit.new()
	_marks_edit.placeholder_text = "Optional comma-separated marks, e.g. kuro_joined, volt_joined, thirty_two"
	_marks_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_row.add_child(_marks_edit)
	box.add_child(m_row)

	# Cleared missions
	var mis_hdr := Label.new()
	mis_hdr.text = "Cleared Missions / Wards"
	box.add_child(mis_hdr)
	_missions_box = GridContainer.new()
	_missions_box.columns = 4
	box.add_child(_missions_box)

	# Finished quests
	var q_hdr := Label.new()
	q_hdr.text = "Finished Side Quests"
	box.add_child(q_hdr)
	_quests_box = GridContainer.new()
	_quests_box.columns = 3
	box.add_child(_quests_box)

	_status_lbl = Label.new()
	_status_lbl.add_theme_color_override(&"font_color", COLOR_MUTED)
	add_child(_status_lbl)


func _apply_preset(name: String) -> void:
	for chk: CheckBox in _mission_checks.values():
		chk.button_pressed = false
	for chk: CheckBox in _quest_checks.values():
		chk.button_pressed = false
	match name:
		"Fresh Start":
			for hid: StringName in _hero_checks:
				(_hero_checks[hid] as CheckBox).button_pressed = hid == &"renji"
			_lead_opt.select(0)
			_partner_opt.select(0)
			_level_spin.value = 1
			_credits_spin.value = 0
			_marks_edit.text = ""
		"Mid-Game (All 4 Heroes)":
			for hid: StringName in _hero_checks:
				(_hero_checks[hid] as CheckBox).button_pressed = true
			_lead_opt.select(0)
			_partner_opt.select(2)
			_level_spin.value = 10
			_credits_spin.value = 1200
			for mid: StringName in [&"cinder_ward", &"ward7"]:
				if _mission_checks.has(mid):
					(_mission_checks[mid] as CheckBox).button_pressed = true
			_marks_edit.text = "sakura_joined, kuro_joined, volt_joined"
		"Late-Game (Demo End)":
			for hid: StringName in _hero_checks:
				(_hero_checks[hid] as CheckBox).button_pressed = true
			_lead_opt.select(0)
			_partner_opt.select(2)
			_level_spin.value = 20
			_credits_spin.value = 3000
			for mid: StringName in [&"cinder_ward", &"ward7", &"flooded_metro", &"dock19", &"city_centre"]:
				if _mission_checks.has(mid):
					(_mission_checks[mid] as CheckBox).button_pressed = true
			_marks_edit.text = "sakura_joined, kuro_joined, volt_joined, thirty_two"
	_set_status("Applied preset: %s." % name, false)


func _on_play() -> void:
	if _scene_opt.selected < 0:
		_set_status("Pick a start scene first.", true)
		return
	var scene_path := String(_scene_opt.get_item_metadata(_scene_opt.selected))
	var unlocked: Array[String] = []
	for hid: StringName in _hero_checks:
		if (_hero_checks[hid] as CheckBox).button_pressed:
			unlocked.append(String(hid))
	if unlocked.is_empty():
		unlocked.append("renji")

	var lead := String(_lead_opt.get_item_metadata(_lead_opt.selected))
	if not (lead in unlocked):
		unlocked.append(lead)
	var pair: Array[String] = [lead]
	var partner := String(_partner_opt.get_item_metadata(_partner_opt.selected))
	if partner != "" and partner != lead:
		if not (partner in unlocked):
			unlocked.append(partner)
		pair.append(partner)

	var cleared: Array[String] = []
	for mid: StringName in _mission_checks:
		if (_mission_checks[mid] as CheckBox).button_pressed:
			cleared.append(String(mid))

	var done_q: Array[String] = []
	for qid: StringName in _quest_checks:
		if (_quest_checks[qid] as CheckBox).button_pressed:
			done_q.append(String(qid))

	var marks: Array[String] = []
	for part in _marks_edit.text.split(",", false):
		var m := part.strip_edges()
		if m != "":
			marks.append(m)

	var cfg := {
		"unlocked": unlocked,
		"pair": pair,
		"level": int(_level_spin.value),
		"credits": int(_credits_spin.value),
		"cleared_missions": cleared,
		"quests_done": done_q,
		"marks": marks,
	}
	var err := StudioData.write_playtest(cfg)
	if err != OK:
		_set_status("Could not write playtest file (error %d)." % err, true)
		return
	_set_status("Launching %s..." % scene_path.get_file(), false)
	EditorInterface.play_custom_scene(scene_path)


func _set_status(msg: String, is_err: bool) -> void:
	_status_lbl.text = msg
	_status_lbl.add_theme_color_override(&"font_color", COLOR_WARN if is_err else COLOR_OK)
