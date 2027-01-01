@tool
class_name BossEditorPanel
extends Control
## Main Godot Editor UI for the Boss Editor plugin.
## Lets designers create and edit BossData resources, attach or build sprite
## sheets (anims.json), tune stats/predictability/moves/specials, preview
## animations with hitboxes, and place bosses directly into level scenes.

var _current_boss: BossData
var _current_path := ""
var _selected_move_idx := -1
var _selected_anim_idx := -1
var _sheet_spec: Dictionary = {}
var _suppress_signals := false

# Top toolbar
var _boss_picker: OptionButton
var _status_label: Label
var _file_dialog: EditorFileDialog
var _file_dialog_mode := ""  # "json" or "png"
var _delete_confirm: ConfirmationDialog

# Tab 1: Level Placement
var _level_picker: OptionButton
var _arena_left_spin: SpinBox
var _arena_width_spin: SpinBox
var _trigger_offset_spin: SpinBox
var _floor_y_spin: SpinBox
var _spawn_offset_spin: SpinBox
var _level_boss_list: ItemList
var _level_bosses_cache: Array[Dictionary] = []

# Tab 2: Sprite Sheet & Preview
var _sheet_picker: OptionButton
var _sheet_path_edit: LineEdit
var _png_file_edit: LineEdit
var _cell_w_spin: SpinBox
var _cell_h_spin: SpinBox
var _anchor_x_spin: SpinBox
var _anchor_y_spin: SpinBox
var _density_spin: SpinBox
var _anim_list: ItemList
var _anim_name_edit: LineEdit
var _anim_row_spin: SpinBox
var _anim_frames_spin: SpinBox
var _anim_fps_spin: SpinBox
var _anim_loop_check: CheckBox
var _preview_sprite: AnimatedSprite2D
var _preview_overlay: Node2D
var _preview_zoom_spin: SpinBox
var _preview_hitbox_check: CheckBox

# Tab 3: Stats & Predictability
var _id_edit: LineEdit
var _name_edit: LineEdit
var _subtitle_edit: LineEdit
var _tint_picker: ColorPickerButton
var _body_w_spin: SpinBox
var _body_h_spin: SpinBox
var _hurt_w_spin: SpinBox
var _hurt_h_spin: SpinBox
var _hp_spin: SpinBox
var _walk_spin: SpinBox
var _sight_spin: SpinBox
var _close_spin: SpinBox
var _power_spin: SpinBox
var _bite_spin: SpinBox
var _pace_spin: SpinBox
var _poise_max_spin: SpinBox
var _poise_stagger_spin: SpinBox
var _poise_wait_spin: SpinBox
var _poise_refill_spin: SpinBox
var _braced_spin: SpinBox
var _opening_spin: SpinBox
var _stagger_scale_spin: SpinBox
var _parry_open_spin: SpinBox
var _turns_at_spin: SpinBox
var _last_stand_spin: SpinBox
var _weak_bonus_spin: SpinBox
var _weak_words_edit: LineEdit
var _super_most_spin: SpinBox
var _finisher_most_spin: SpinBox
var _aegis_max_spin: SpinBox
var _aegis_front_check: CheckBox
var _aegis_regen_spin: SpinBox
var _aegis_breakers_spin: SpinBox
var _pred_mult_spin: SpinBox
var _pred_mult_slider: HSlider
var _pred_summary_label: Label
var _late_swings_spin: SpinBox
var _patience_spin: SpinBox
var _patience_late_spin: SpinBox
var _counter_open_spin: SpinBox
var _ans_mash_opt: OptionButton
var _ans_guard_opt: OptionButton
var _ans_jump_opt: OptionButton
var _ans_heal_opt: OptionButton
var _phase_two_opt: OptionButton

# Tab 4: Moves & Specials
var _move_list: ItemList
var _move_detail_box: Control
var _mv_id_edit: LineEdit
var _mv_anim_edit: LineEdit
var _mv_anim_opt: OptionButton
var _mv_special_check: CheckBox
var _mv_special_kind: OptionButton
var _mv_windup_spin: SpinBox
var _mv_active_spin: SpinBox
var _mv_recovery_spin: SpinBox
var _mv_cooldown_spin: SpinBox
var _mv_damage_spin: SpinBox
var _mv_hb_x: SpinBox
var _mv_hb_y: SpinBox
var _mv_hb_w: SpinBox
var _mv_hb_h: SpinBox
var _mv_kb_x: SpinBox
var _mv_kb_y: SpinBox
var _mv_hitstun_spin: SpinBox
var _mv_lunge_spin: SpinBox
var _mv_launches_check: CheckBox
var _mv_unblockable_check: CheckBox
var _mv_armour_check: CheckBox
var _mv_ember_spin: SpinBox
var _mv_hitstop_spin: SpinBox
var _mv_shake_spin: SpinBox
var _mv_stuck_spin: SpinBox
var _mv_min_range: SpinBox
var _mv_max_range: SpinBox
var _mv_weight_spin: SpinBox
var _mv_phase_spin: SpinBox
var _mv_followup_opt: OptionButton
var _mv_special_box: Control
var _mv_sp_count: SpinBox
var _mv_sp_speed: SpinBox
var _mv_sp_spread: SpinBox
var _mv_sp_wait: SpinBox
var _mv_sp_color: ColorPickerButton
var _mv_sp_bonus: SpinBox
var _mv_sp_summon_opt: OptionButton

# Tab 5: Entrance, Music & Rewards
var _music_opt: OptionButton
var _song_kick_spin: SpinBox
var _choruses_edit: LineEdit
var _meeting_edit: TextEdit
var _weak_hint_edit: TextEdit
var _xp_spin: SpinBox
var _credit_spin: SpinBox
var _drop_opt: OptionButton
var _salvage_edit: LineEdit
var _salvage_chance_spin: SpinBox
var _supply_mult_spin: SpinBox


func _ready() -> void:
	_build_ui()
	refresh_catalogue()
	if _boss_picker.item_count > 0:
		_load_boss_by_index(0)
	else:
		_on_new_boss()


# ------------------------------------------------------------------ UI setup

func _build_ui() -> void:
	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	root_vbox.add_theme_constant_override(&"separation", 6)
	add_child(root_vbox)

	# Toolbar
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 6)
	root_vbox.add_child(bar)

	var title := Label.new()
	title.text = "Boss Editor"
	bar.add_child(title)

	_boss_picker = OptionButton.new()
	_boss_picker.custom_minimum_size = Vector2(220, 0)
	_boss_picker.item_selected.connect(_load_boss_by_index)
	bar.add_child(_boss_picker)

	_add_btn(bar, "New Boss", _on_new_boss)
	_add_btn(bar, "Duplicate", _on_duplicate_boss)
	_add_btn(bar, "Save Boss", _on_save_boss)
	_add_btn(bar, "Validate", _on_validate_boss)
	_add_btn(bar, "Delete", _on_delete_boss_prompt)
	_add_btn(bar, "Refresh", refresh_catalogue)

	_status_label = Label.new()
	_status_label.size_flags_horizontal = SIZE_EXPAND_FILL
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status_label.text = "Ready."
	bar.add_child(_status_label)

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = SIZE_EXPAND_FILL
	tabs.size_flags_horizontal = SIZE_EXPAND_FILL
	root_vbox.add_child(tabs)

	tabs.add_child(_build_level_tab())
	tabs.add_child(_build_sheet_tab())
	tabs.add_child(_build_stats_tab())
	tabs.add_child(_build_moves_tab())
	tabs.add_child(_build_encounter_tab())

	_file_dialog = EditorFileDialog.new()
	_file_dialog.file_mode = EditorFileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.access = EditorFileDialog.ACCESS_RESOURCES
	_file_dialog.file_selected.connect(_on_file_dialog_selected)
	add_child(_file_dialog)

	_delete_confirm = ConfirmationDialog.new()
	_delete_confirm.dialog_text = "Delete this boss resource file from disk?"
	_delete_confirm.confirmed.connect(_on_delete_boss_confirmed)
	add_child(_delete_confirm)


func _build_level_tab() -> Control:
	var tab := VBoxContainer.new()
	tab.name = "Levels"
	tab.add_theme_constant_override(&"separation", 8)

	var top := HBoxContainer.new()
	tab.add_child(top)
	top.add_child(_make_label("Target Level:"))
	_level_picker = OptionButton.new()
	_level_picker.size_flags_horizontal = SIZE_EXPAND_FILL
	_level_picker.item_selected.connect(func(_i: int) -> void: _refresh_level_bosses())
	top.add_child(_level_picker)
	_add_btn(top, "Open Level in Editor", _on_open_level)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override(&"h_separation", 10)
	grid.add_theme_constant_override(&"v_separation", 6)
	tab.add_child(grid)

	_arena_left_spin = _add_spin(grid, "Arena Left (px)", -20000.0, 50000.0, 10.0, 1200.0)
	_arena_width_spin = _add_spin(grid, "Arena Width (px)", 160.0, 4000.0, 10.0, 960.0)
	_trigger_offset_spin = _add_spin(grid, "Trigger Offset (px)", 16.0, 1200.0, 10.0, 160.0)
	_floor_y_spin = _add_spin(grid, "Floor Y (px)", -4000.0, 4000.0, 4.0, 150.0)
	_spawn_offset_spin = _add_spin(grid, "Spawn Offset from Right", 40.0, 800.0, 10.0, 200.0)
	_spawn_offset_spin.value_changed.connect(func(v: float) -> void:
		if _current_boss and not _suppress_signals:
			_current_boss.spawn_offset_x = v)

	var actions := HBoxContainer.new()
	tab.add_child(actions)
	_add_btn(actions, "Place / Update Current Boss in Level", _on_place_in_level)
	_add_btn(actions, "Load Selected Placed Boss", _on_load_placed_boss)
	_add_btn(actions, "Remove Selected from Level", _on_remove_from_level)

	tab.add_child(_make_label("Custom Bosses Placed in This Level:"))
	_level_boss_list = ItemList.new()
	_level_boss_list.size_flags_vertical = SIZE_EXPAND_FILL
	_level_boss_list.item_selected.connect(_on_level_boss_selected)
	tab.add_child(_level_boss_list)
	return tab


func _build_sheet_tab() -> Control:
	var split := HSplitContainer.new()
	split.name = "Sprite Sheet"
	split.size_flags_vertical = SIZE_EXPAND_FILL

	# Left: sheet settings and animation rows
	var left := VBoxContainer.new()
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	left.custom_minimum_size = Vector2(380, 0)
	left.add_theme_constant_override(&"separation", 6)
	split.add_child(left)

	var row1 := HBoxContainer.new()
	left.add_child(row1)
	row1.add_child(_make_label("Existing Sheet:"))
	_sheet_picker = OptionButton.new()
	_sheet_picker.size_flags_horizontal = SIZE_EXPAND_FILL
	_sheet_picker.item_selected.connect(_on_sheet_picked)
	row1.add_child(_sheet_picker)

	var row2 := HBoxContainer.new()
	left.add_child(row2)
	row2.add_child(_make_label("anims.json:"))
	_sheet_path_edit = LineEdit.new()
	_sheet_path_edit.size_flags_horizontal = SIZE_EXPAND_FILL
	_sheet_path_edit.text_submitted.connect(func(t: String) -> void: _apply_sheet_path(t))
	row2.add_child(_sheet_path_edit)
	_add_btn(row2, "Browse .json", _on_browse_json)
	_add_btn(row2, "Import .png", _on_browse_png)

	var meta_grid := GridContainer.new()
	meta_grid.columns = 4
	left.add_child(meta_grid)
	meta_grid.add_child(_make_label("PNG File"))
	_png_file_edit = LineEdit.new()
	_png_file_edit.text = "sheet.png"
	meta_grid.add_child(_png_file_edit)
	_density_spin = _add_spin(meta_grid, "Density", 1, 8, 1, 1)
	_cell_w_spin = _add_spin(meta_grid, "Cell W", 8, 1024, 1, 64)
	_cell_h_spin = _add_spin(meta_grid, "Cell H", 8, 1024, 1, 64)
	_anchor_x_spin = _add_spin(meta_grid, "Anchor X", 0, 1024, 1, 32)
	_anchor_y_spin = _add_spin(meta_grid, "Anchor Y", 0, 1024, 1, 60)

	left.add_child(_make_label("Animations (row-based sheet):"))
	_anim_list = ItemList.new()
	_anim_list.size_flags_vertical = SIZE_EXPAND_FILL
	_anim_list.custom_minimum_size = Vector2(0, 140)
	_anim_list.item_selected.connect(_on_anim_row_selected)
	left.add_child(_anim_list)

	var anim_grid := GridContainer.new()
	anim_grid.columns = 4
	left.add_child(anim_grid)
	anim_grid.add_child(_make_label("Name"))
	_anim_name_edit = LineEdit.new()
	_anim_name_edit.placeholder_text = "idle"
	anim_grid.add_child(_anim_name_edit)
	_anim_row_spin = _add_spin(anim_grid, "Row", 0, 64, 1, 0)
	_anim_frames_spin = _add_spin(anim_grid, "Frames", 1, 64, 1, 4)
	_anim_fps_spin = _add_spin(anim_grid, "FPS", 1.0, 60.0, 0.5, 8.0)
	_anim_loop_check = CheckBox.new()
	_anim_loop_check.text = "Loop"
	anim_grid.add_child(_anim_loop_check)

	var anim_btns := HBoxContainer.new()
	left.add_child(anim_btns)
	_add_btn(anim_btns, "Add / Update Row", _on_anim_row_upsert)
	_add_btn(anim_btns, "Remove Row", _on_anim_row_remove)
	_add_btn(anim_btns, "Save anims.json", _on_save_anims_json)

	# Right: live sprite + hitbox preview
	var right := VBoxContainer.new()
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	split.add_child(right)

	var prev_bar := HBoxContainer.new()
	right.add_child(prev_bar)
	prev_bar.add_child(_make_label("Live Preview"))
	_preview_zoom_spin = _add_spin(prev_bar, "Zoom", 1.0, 6.0, 0.5, 2.0)
	_preview_zoom_spin.value_changed.connect(func(_v: float) -> void: _update_preview_transform())
	_preview_hitbox_check = CheckBox.new()
	_preview_hitbox_check.text = "Show Selected Move Hitbox"
	_preview_hitbox_check.button_pressed = true
	_preview_hitbox_check.toggled.connect(func(_on: bool) -> void: _redraw_preview_overlay())
	prev_bar.add_child(_preview_hitbox_check)

	var vpc := SubViewportContainer.new()
	vpc.stretch = true
	vpc.size_flags_vertical = SIZE_EXPAND_FILL
	vpc.size_flags_horizontal = SIZE_EXPAND_FILL
	right.add_child(vpc)

	var vp := SubViewport.new()
	vp.transparent_bg = false
	vp.handle_input_locally = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vpc.add_child(vp)

	var bg := ColorRect.new()
	bg.color = Color(0.11, 0.12, 0.16, 1.0)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	vp.add_child(bg)

	var stage := Node2D.new()
	stage.position = Vector2(200, 220)
	vp.add_child(stage)

	_preview_sprite = AnimatedSprite2D.new()
	_preview_sprite.centered = false
	stage.add_child(_preview_sprite)

	_preview_overlay = Node2D.new()
	_preview_overlay.draw.connect(_on_draw_preview_overlay)
	stage.add_child(_preview_overlay)
	_update_preview_transform()

	return split


func _build_stats_tab() -> Control:
	var scroll := ScrollContainer.new()
	scroll.name = "Stats & Predictability"
	scroll.size_flags_vertical = SIZE_EXPAND_FILL

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = SIZE_EXPAND_FILL
	vbox.add_theme_constant_override(&"separation", 10)
	scroll.add_child(vbox)

	# Identity
	vbox.add_child(_make_section_label("Identity & Body"))
	var id_grid := GridContainer.new()
	id_grid.columns = 4
	vbox.add_child(id_grid)
	id_grid.add_child(_make_label("Boss ID"))
	_id_edit = LineEdit.new()
	_id_edit.text_changed.connect(func(t: String) -> void:
		if _current_boss and not _suppress_signals: _current_boss.id = StringName(t.strip_edges()))
	id_grid.add_child(_id_edit)

	id_grid.add_child(_make_label("Display Name"))
	_name_edit = LineEdit.new()
	_name_edit.text_changed.connect(func(t: String) -> void:
		if _current_boss and not _suppress_signals: _current_boss.display_name = t)
	id_grid.add_child(_name_edit)

	id_grid.add_child(_make_label("Subtitle"))
	_subtitle_edit = LineEdit.new()
	_subtitle_edit.text_changed.connect(func(t: String) -> void:
		if _current_boss and not _suppress_signals: _current_boss.subtitle = t)
	id_grid.add_child(_subtitle_edit)

	id_grid.add_child(_make_label("Tint"))
	_tint_picker = ColorPickerButton.new()
	_tint_picker.color_changed.connect(func(c: Color) -> void:
		if _current_boss and not _suppress_signals:
			_current_boss.tint = c
			if is_instance_valid(_preview_sprite):
				_preview_sprite.self_modulate = c)
	id_grid.add_child(_tint_picker)

	_body_w_spin = _add_spin(id_grid, "Body W", 8, 200, 1, 22)
	_body_h_spin = _add_spin(id_grid, "Body H", 16, 240, 1, 62)
	_hurt_w_spin = _add_spin(id_grid, "Hurtbox W", 8, 220, 1, 28)
	_hurt_h_spin = _add_spin(id_grid, "Hurtbox H", 16, 260, 1, 68)
	for s in [_body_w_spin, _body_h_spin, _hurt_w_spin, _hurt_h_spin]:
		s.value_changed.connect(func(_v: float) -> void: _sync_stats_to_boss())

	# Predictability & Reading
	vbox.add_child(_make_section_label("Predictability Multiplier & Player Reading"))
	var pred_row := HBoxContainer.new()
	vbox.add_child(pred_row)
	pred_row.add_child(_make_label("Predictability Multiplier"))
	_pred_mult_slider = HSlider.new()
	_pred_mult_slider.min_value = 0.0
	_pred_mult_slider.max_value = 3.0
	_pred_mult_slider.step = 0.05
	_pred_mult_slider.size_flags_horizontal = SIZE_EXPAND_FILL
	pred_row.add_child(_pred_mult_slider)
	_pred_mult_spin = SpinBox.new()
	_pred_mult_spin.min_value = 0.0
	_pred_mult_spin.max_value = 3.0
	_pred_mult_spin.step = 0.05
	pred_row.add_child(_pred_mult_spin)

	_pred_mult_slider.value_changed.connect(func(v: float) -> void:
		if not _suppress_signals:
			_suppress_signals = true
			_pred_mult_spin.value = v
			_suppress_signals = false
			_sync_stats_to_boss())
	_pred_mult_spin.value_changed.connect(func(v: float) -> void:
		if not _suppress_signals:
			_suppress_signals = true
			_pred_mult_slider.value = v
			_suppress_signals = false
			_sync_stats_to_boss())

	_pred_summary_label = Label.new()
	vbox.add_child(_pred_summary_label)

	var read_grid := GridContainer.new()
	read_grid.columns = 4
	vbox.add_child(read_grid)
	_late_swings_spin = _add_spin(read_grid, "Base Late Swings", 0.0, 1.0, 0.05, 0.18)
	_patience_spin = _add_spin(read_grid, "Patience (P1)", 0.0, 12.0, 0.5, 5.5)
	_patience_late_spin = _add_spin(read_grid, "Patience (P2)", 0.0, 12.0, 0.5, 4.5)
	_counter_open_spin = _add_spin(read_grid, "Counter Opening (s)", 0.2, 4.0, 0.1, 1.5)
	for s in [_late_swings_spin, _patience_spin, _patience_late_spin, _counter_open_spin]:
		s.value_changed.connect(func(_v: float) -> void: _sync_stats_to_boss())

	_ans_mash_opt = _add_option(read_grid, "Answer: Mashing")
	_ans_guard_opt = _add_option(read_grid, "Answer: Guarding")
	_ans_jump_opt = _add_option(read_grid, "Answer: Jumping")
	_ans_heal_opt = _add_option(read_grid, "Punish Heal Move")
	_phase_two_opt = _add_option(read_grid, "Phase 2 Opener")
	for opt in [_ans_mash_opt, _ans_guard_opt, _ans_jump_opt, _ans_heal_opt, _phase_two_opt]:
		opt.item_selected.connect(func(_i: int) -> void: _sync_stats_to_boss())

	# Core Combat & Poise
	vbox.add_child(_make_section_label("Core Stats, Damage & Poise"))
	var stat_grid := GridContainer.new()
	stat_grid.columns = 4
	vbox.add_child(stat_grid)
	_hp_spin = _add_spin(stat_grid, "Max HP", 50, 50000, 25, 1500)
	_power_spin = _add_spin(stat_grid, "Damage Power Mult", 0.1, 10.0, 0.05, 1.6)
	_bite_spin = _add_spin(stat_grid, "Armour Bite", 0.0, 1.0, 0.05, 0.6)
	_pace_spin = _add_spin(stat_grid, "Pace (Wind-up Mult)", 0.3, 2.5, 0.05, 1.0)
	_walk_spin = _add_spin(stat_grid, "Walk Speed", 10.0, 400.0, 2.0, 72.0)
	_sight_spin = _add_spin(stat_grid, "Sight Range", 100.0, 2400.0, 20.0, 1200.0)
	_close_spin = _add_spin(stat_grid, "Close Range", 20.0, 300.0, 4.0, 64.0)
	_poise_max_spin = _add_spin(stat_grid, "Poise Max", 20.0, 2000.0, 10.0, 260.0)
	_poise_stagger_spin = _add_spin(stat_grid, "Poise Stagger (s)", 0.5, 8.0, 0.1, 2.8)
	_poise_wait_spin = _add_spin(stat_grid, "Poise Wait (s)", 0.5, 10.0, 0.1, 2.5)
	_poise_refill_spin = _add_spin(stat_grid, "Poise Refill/s", 5.0, 200.0, 5.0, 45.0)
	_braced_spin = _add_spin(stat_grid, "Braced Mult", 0.0, 1.0, 0.05, 0.3)
	_opening_spin = _add_spin(stat_grid, "Opening Mult", 1.0, 3.0, 0.05, 1.25)
	_stagger_scale_spin = _add_spin(stat_grid, "Stagger Mult", 1.0, 3.0, 0.05, 1.3)
	_parry_open_spin = _add_spin(stat_grid, "Parry Opening (s)", 0.1, 3.0, 0.05, 0.5)
	_turns_at_spin = _add_spin(stat_grid, "Phase 2 HP Share", 0.0, 1.0, 0.05, 0.5)
	_last_stand_spin = _add_spin(stat_grid, "Last Stand HP Share", 0.0, 1.0, 0.05, 0.25)
	_weak_bonus_spin = _add_spin(stat_grid, "Weak Point Mult", 1.0, 4.0, 0.05, 1.5)
	_super_most_spin = _add_spin(stat_grid, "Super HP Cap", 0.01, 1.0, 0.01, 0.15)
	_finisher_most_spin = _add_spin(stat_grid, "Finisher HP Cap", 0.01, 1.0, 0.01, 0.26)
	stat_grid.add_child(_make_label("Weak Point Text"))
	_weak_words_edit = LineEdit.new()
	_weak_words_edit.text_changed.connect(func(_t: String) -> void: _sync_stats_to_boss())
	stat_grid.add_child(_weak_words_edit)

	for s in [
		_hp_spin, _power_spin, _bite_spin, _pace_spin, _walk_spin, _sight_spin,
		_close_spin, _poise_max_spin, _poise_stagger_spin, _poise_wait_spin,
		_poise_refill_spin, _braced_spin, _opening_spin, _stagger_scale_spin,
		_parry_open_spin, _turns_at_spin, _last_stand_spin, _weak_bonus_spin,
		_super_most_spin, _finisher_most_spin,
	]:
		s.value_changed.connect(func(_v: float) -> void: _sync_stats_to_boss())

	# Aegis
	vbox.add_child(_make_section_label("Aegis Shield"))
	var aegis_grid := GridContainer.new()
	aegis_grid.columns = 4
	vbox.add_child(aegis_grid)
	_aegis_max_spin = _add_spin(aegis_grid, "Aegis Max (0 = off)", 0, 2000, 10, 0)
	_aegis_regen_spin = _add_spin(aegis_grid, "Aegis Regen (s)", 0.5, 20.0, 0.5, 4.0)
	_aegis_breakers_spin = _add_spin(aegis_grid, "Breakers Needed", 1, 5, 1, 1)
	_aegis_front_check = CheckBox.new()
	_aegis_front_check.text = "Front Only"
	_aegis_front_check.button_pressed = true
	_aegis_front_check.toggled.connect(func(_on: bool) -> void: _sync_stats_to_boss())
	aegis_grid.add_child(_aegis_front_check)
	for s in [_aegis_max_spin, _aegis_regen_spin, _aegis_breakers_spin]:
		s.value_changed.connect(func(_v: float) -> void: _sync_stats_to_boss())

	return scroll


func _build_moves_tab() -> Control:
	var split := HSplitContainer.new()
	split.name = "Moves & Specials"
	split.size_flags_vertical = SIZE_EXPAND_FILL

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(230, 0)
	left.add_theme_constant_override(&"separation", 6)
	split.add_child(left)

	_move_list = ItemList.new()
	_move_list.size_flags_vertical = SIZE_EXPAND_FILL
	_move_list.item_selected.connect(_on_move_selected)
	left.add_child(_move_list)

	var mv_btns_1 := HBoxContainer.new()
	left.add_child(mv_btns_1)
	_add_btn(mv_btns_1, "+ Move", func() -> void: _on_add_move(false))
	_add_btn(mv_btns_1, "+ Special", func() -> void: _on_add_move(true))
	_add_btn(mv_btns_1, "Dup", _on_duplicate_move)

	var mv_btns_2 := HBoxContainer.new()
	left.add_child(mv_btns_2)
	_add_btn(mv_btns_2, "Up", func() -> void: _on_reorder_move(-1))
	_add_btn(mv_btns_2, "Down", func() -> void: _on_reorder_move(1))
	_add_btn(mv_btns_2, "Remove", _on_remove_move)

	var right_scroll := ScrollContainer.new()
	right_scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	right_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	split.add_child(right_scroll)

	var box := VBoxContainer.new()
	box.size_flags_horizontal = SIZE_EXPAND_FILL
	box.add_theme_constant_override(&"separation", 8)
	right_scroll.add_child(box)
	_move_detail_box = box

	var g1 := GridContainer.new()
	g1.columns = 4
	box.add_child(g1)
	g1.add_child(_make_label("Move ID"))
	_mv_id_edit = LineEdit.new()
	_mv_id_edit.text_changed.connect(func(_t: String) -> void: _sync_move_from_ui())
	g1.add_child(_mv_id_edit)

	g1.add_child(_make_label("Animation"))
	var anim_hbox := HBoxContainer.new()
	g1.add_child(anim_hbox)
	_mv_anim_opt = OptionButton.new()
	_mv_anim_opt.item_selected.connect(func(idx: int) -> void:
		if not _suppress_signals and idx > 0:
			_mv_anim_edit.text = _mv_anim_opt.get_item_text(idx)
			_sync_move_from_ui())
	anim_hbox.add_child(_mv_anim_opt)
	_mv_anim_edit = LineEdit.new()
	_mv_anim_edit.size_flags_horizontal = SIZE_EXPAND_FILL
	_mv_anim_edit.text_changed.connect(func(_t: String) -> void: _sync_move_from_ui())
	anim_hbox.add_child(_mv_anim_edit)

	_mv_special_check = CheckBox.new()
	_mv_special_check.text = "Is Special"
	_mv_special_check.toggled.connect(func(_on: bool) -> void: _sync_move_from_ui())
	g1.add_child(_mv_special_check)

	_mv_special_kind = _add_option(g1, "Special Kind")
	for label_text: String in BossMoveData.SPECIAL_LABELS:
		_mv_special_kind.add_item(label_text)
	_mv_special_kind.item_selected.connect(func(_i: int) -> void:
		_sync_move_from_ui()
		_update_special_visibility())

	box.add_child(_make_section_label("Timing, Damage & Hitbox"))
	var g2 := GridContainer.new()
	g2.columns = 4
	box.add_child(g2)
	_mv_windup_spin = _add_spin(g2, "Wind-up (s)", 0.05, 4.0, 0.01, 0.45)
	_mv_active_spin = _add_spin(g2, "Active (s)", 0.05, 4.0, 0.01, 0.16)
	_mv_recovery_spin = _add_spin(g2, "Recovery (s)", 0.0, 4.0, 0.01, 0.55)
	_mv_cooldown_spin = _add_spin(g2, "Cooldown (s)", 0.0, 6.0, 0.05, 0.8)
	_mv_damage_spin = _add_spin(g2, "Base Damage", 0, 500, 1, 12)
	_mv_hitstun_spin = _add_spin(g2, "Hitstun (s)", 0.0, 2.0, 0.02, 0.35)
	_mv_lunge_spin = _add_spin(g2, "Lunge (px/s)", -400.0, 1200.0, 10.0, 0.0)
	_mv_stuck_spin = _add_spin(g2, "Miss Stuck (s)", 0.0, 5.0, 0.1, 0.0)
	_mv_hb_x = _add_spin(g2, "Hitbox X", -200, 200, 1, 0)
	_mv_hb_y = _add_spin(g2, "Hitbox Y", -200, 50, 1, -56)
	_mv_hb_w = _add_spin(g2, "Hitbox W", 0, 300, 1, 60)
	_mv_hb_h = _add_spin(g2, "Hitbox H", 0, 300, 1, 28)
	_mv_kb_x = _add_spin(g2, "Knockback X", -600, 800, 10, 180)
	_mv_kb_y = _add_spin(g2, "Knockback Y", -600, 400, 10, -90)
	_mv_ember_spin = _add_spin(g2, "Ember Drain", 0.0, 100.0, 1.0, 0.0)
	_mv_hitstop_spin = _add_spin(g2, "Hitstop (s)", 0.0, 0.5, 0.01, 0.07)
	_mv_shake_spin = _add_spin(g2, "Shake", 0.0, 12.0, 0.5, 2.5)

	var flags := HBoxContainer.new()
	box.add_child(flags)
	_mv_unblockable_check = CheckBox.new()
	_mv_unblockable_check.text = "Unblockable (Red Flash)"
	_mv_armour_check = CheckBox.new()
	_mv_armour_check.text = "Armour"
	_mv_launches_check = CheckBox.new()
	_mv_launches_check.text = "Launches"
	for c in [_mv_unblockable_check, _mv_armour_check, _mv_launches_check]:
		c.toggled.connect(func(_on: bool) -> void: _sync_move_from_ui())
		flags.add_child(c)

	box.add_child(_make_section_label("AI Range, Phase & Combos"))
	var g3 := GridContainer.new()
	g3.columns = 4
	box.add_child(g3)
	_mv_min_range = _add_spin(g3, "Min Range", 0.0, 1200.0, 5.0, 0.0)
	_mv_max_range = _add_spin(g3, "Max Range", 10.0, 1400.0, 5.0, 120.0)
	_mv_weight_spin = _add_spin(g3, "Weight", 0.0, 10.0, 0.1, 1.0)
	_mv_phase_spin = _add_spin(g3, "Min Phase (1-3)", 1, 3, 1, 1)
	_mv_followup_opt = _add_option(g3, "Combo Follow-up")
	_mv_followup_opt.item_selected.connect(func(_i: int) -> void: _sync_move_from_ui())

	var sp_box := VBoxContainer.new()
	box.add_child(sp_box)
	_mv_special_box = sp_box
	sp_box.add_child(_make_section_label("Special Attack Parameters"))
	var g4 := GridContainer.new()
	g4.columns = 4
	sp_box.add_child(g4)
	_mv_sp_count = _add_spin(g4, "Count", 1, 10, 1, 1)
	_mv_sp_speed = _add_spin(g4, "Speed", 40.0, 900.0, 10.0, 280.0)
	_mv_sp_spread = _add_spin(g4, "Spread / Spacing", 0.0, 300.0, 5.0, 24.0)
	_mv_sp_wait = _add_spin(g4, "Strike Wait (s)", 0.1, 3.0, 0.05, 0.85)
	_mv_sp_bonus = _add_spin(g4, "Roar Damage Bonus", 0, 50, 1, 0)
	g4.add_child(_make_label("Special Colour"))
	_mv_sp_color = ColorPickerButton.new()
	_mv_sp_color.color_changed.connect(func(_c: Color) -> void: _sync_move_from_ui())
	g4.add_child(_mv_sp_color)
	_mv_sp_summon_opt = _add_option(g4, "Summon Scene")
	_mv_sp_summon_opt.item_selected.connect(func(_i: int) -> void: _sync_move_from_ui())

	for s in [
		_mv_windup_spin, _mv_active_spin, _mv_recovery_spin, _mv_cooldown_spin,
		_mv_damage_spin, _mv_hitstun_spin, _mv_lunge_spin, _mv_stuck_spin,
		_mv_hb_x, _mv_hb_y, _mv_hb_w, _mv_hb_h, _mv_kb_x, _mv_kb_y,
		_mv_ember_spin, _mv_hitstop_spin, _mv_shake_spin, _mv_min_range,
		_mv_max_range, _mv_weight_spin, _mv_phase_spin, _mv_sp_count,
		_mv_sp_speed, _mv_sp_spread, _mv_sp_wait, _mv_sp_bonus,
	]:
		s.value_changed.connect(func(_v: float) -> void:
			_sync_move_from_ui()
			_redraw_preview_overlay())

	return split


func _build_encounter_tab() -> Control:
	var scroll := ScrollContainer.new()
	scroll.name = "Entrance, Music & Rewards"
	scroll.size_flags_vertical = SIZE_EXPAND_FILL

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = SIZE_EXPAND_FILL
	vbox.add_theme_constant_override(&"separation", 8)
	scroll.add_child(vbox)

	vbox.add_child(_make_section_label("Music & Timing"))
	var mg := GridContainer.new()
	mg.columns = 4
	vbox.add_child(mg)
	_music_opt = _add_option(mg, "Boss Music Track")
	_music_opt.item_selected.connect(func(_i: int) -> void: _sync_encounter_to_boss())
	_song_kick_spin = _add_spin(mg, "Song Kicks In (s)", 0.0, 60.0, 0.1, 14.0)
	_song_kick_spin.value_changed.connect(func(_v: float) -> void: _sync_encounter_to_boss())
	mg.add_child(_make_label("Choruses (s, comma-sep)"))
	_choruses_edit = LineEdit.new()
	_choruses_edit.placeholder_text = "55.0, 110.0, 195.0"
	_choruses_edit.text_changed.connect(func(_t: String) -> void: _sync_encounter_to_boss())
	mg.add_child(_choruses_edit)

	vbox.add_child(_make_section_label("Entrance Dialogue & Stage Directions (one per line)"))
	_meeting_edit = TextEdit.new()
	_meeting_edit.custom_minimum_size = Vector2(0, 110)
	_meeting_edit.text_changed.connect(_sync_encounter_to_boss)
	vbox.add_child(_meeting_edit)

	vbox.add_child(_make_section_label("Weakness Hint Lines (one per line)"))
	_weak_hint_edit = TextEdit.new()
	_weak_hint_edit.custom_minimum_size = Vector2(0, 70)
	_weak_hint_edit.text_changed.connect(_sync_encounter_to_boss)
	vbox.add_child(_weak_hint_edit)

	vbox.add_child(_make_section_label("Rewards & Drops"))
	var rg := GridContainer.new()
	rg.columns = 4
	vbox.add_child(rg)
	_xp_spin = _add_spin(rg, "XP Reward", 0, 10000, 10, 300)
	_credit_spin = _add_spin(rg, "Credit Reward", 0, 10000, 5, 60)
	_drop_opt = _add_option(rg, "Guaranteed Drop Item")
	_drop_opt.item_selected.connect(func(_i: int) -> void: _sync_encounter_to_boss())
	rg.add_child(_make_label("Salvage Material ID"))
	_salvage_edit = LineEdit.new()
	_salvage_edit.text_changed.connect(func(_t: String) -> void: _sync_encounter_to_boss())
	rg.add_child(_salvage_edit)
	_salvage_chance_spin = _add_spin(rg, "Salvage Chance", 0.0, 1.0, 0.05, 0.35)
	_supply_mult_spin = _add_spin(rg, "Supply Drop Mult", 0.0, 5.0, 0.1, 1.0)
	for s in [_xp_spin, _credit_spin, _salvage_chance_spin, _supply_mult_spin]:
		s.value_changed.connect(func(_v: float) -> void: _sync_encounter_to_boss())

	return scroll


# ------------------------------------------------------------------ Catalogue & Boss I/O

func refresh_catalogue() -> void:
	_suppress_signals = true
	var prev_boss := _current_path
	_boss_picker.clear()
	var files := BossCatalogue.list_boss_files()
	for i in files.size():
		_boss_picker.add_item(files[i].get_file().get_basename())
		_boss_picker.set_item_metadata(i, files[i])
		if files[i] == prev_boss:
			_boss_picker.select(i)

	var prev_level := _selected_level_path()
	_level_picker.clear()
	var levels := BossCatalogue.list_levels()
	for i in levels.size():
		_level_picker.add_item(levels[i].replace("res://scenes/", ""))
		_level_picker.set_item_metadata(i, levels[i])
		if levels[i] == prev_level:
			_level_picker.select(i)

	_sheet_picker.clear()
	_sheet_picker.add_item("(Select enemy sheet)")
	for s in BossCatalogue.list_sprite_sheets():
		_sheet_picker.add_item(s.get_base_dir().get_file())
		_sheet_picker.set_item_metadata(_sheet_picker.item_count - 1, s)

	_music_opt.clear()
	_music_opt.add_item("(Zone music)")
	for tr in BossCatalogue.list_music_tracks():
		_music_opt.add_item(tr)

	_drop_opt.clear()
	_drop_opt.add_item("(None)")
	for eq in BossCatalogue.list_equipment_ids():
		_drop_opt.add_item(eq)

	_mv_sp_summon_opt.clear()
	for sc in BossCatalogue.list_enemy_scenes():
		_mv_sp_summon_opt.add_item(sc.get_file())
		_mv_sp_summon_opt.set_item_metadata(_mv_sp_summon_opt.item_count - 1, sc)

	_suppress_signals = false
	_refresh_level_bosses()


func _load_boss_by_index(idx: int) -> void:
	if idx < 0 or idx >= _boss_picker.item_count:
		return
	var path := String(_boss_picker.get_item_metadata(idx))
	var res := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as BossData
	if res == null:
		_set_status("Could not load %s" % path)
		return
	_current_boss = res
	_current_path = path
	_populate_ui_from_boss()
	_set_status("Loaded %s" % path.get_file())


func _on_new_boss() -> void:
	var idx := _boss_picker.item_count + 1
	var bid := StringName("custom_boss_%d" % idx)
	_current_boss = BossData.create_default(bid, "Custom Boss %d" % idx)
	_current_path = ""
	_populate_ui_from_boss()
	_set_status("Created new unsaved boss '%s'." % bid)


func _on_duplicate_boss() -> void:
	if _current_boss == null:
		return
	var copy := _current_boss.duplicate(true) as BossData
	copy.id = StringName(String(_current_boss.id) + "_copy")
	copy.display_name = _current_boss.display_name + " Copy"
	_current_boss = copy
	_current_path = ""
	_populate_ui_from_boss()
	_set_status("Duplicated boss (unsaved).")


func _on_save_boss() -> void:
	if _current_boss == null:
		return
	var res := BossCatalogue.save_boss_data(_current_boss, _current_path)
	if not res.get("ok", false):
		_set_status("Save failed: %s" % res.get("error", ""))
		return
	_current_path = String(res["path"])
	if Engine.is_editor_hint():
		EditorInterface.get_resource_filesystem().scan()
	refresh_catalogue()
	_set_status("Saved %s" % _current_path)


func _on_validate_boss() -> void:
	if _current_boss == null:
		return
	var issues := _current_boss.validate()
	if issues.is_empty():
		_set_status("Validation passed: no issues found.")
	else:
		_set_status("Validation: %d issue(s) — %s" % [issues.size(), issues[0]])
		push_warning("Boss Editor validation issues:\n - " + "\n - ".join(issues))


func _on_delete_boss_prompt() -> void:
	if _current_path == "":
		_set_status("Current boss has not been saved yet.")
		return
	_delete_confirm.popup_centered()


func _on_delete_boss_confirmed() -> void:
	if _current_path == "":
		return
	var err := DirAccess.remove_absolute(ProjectSettings.globalize_path(_current_path))
	if err != OK:
		_set_status("Failed to delete %s (code %d)." % [_current_path, err])
		return
	_current_path = ""
	if Engine.is_editor_hint():
		EditorInterface.get_resource_filesystem().scan()
	refresh_catalogue()
	if _boss_picker.item_count > 0:
		_load_boss_by_index(0)
	else:
		_on_new_boss()
	_set_status("Deleted boss resource.")


# ------------------------------------------------------------------ Level Placement

func _selected_level_path() -> String:
	var idx := _level_picker.selected
	if idx < 0 or idx >= _level_picker.item_count:
		return ""
	return String(_level_picker.get_item_metadata(idx))


func _refresh_level_bosses() -> void:
	_level_boss_list.clear()
	_level_bosses_cache.clear()
	var path := _selected_level_path()
	if path == "":
		return
	_level_bosses_cache = BossCatalogue.list_bosses_in_level(path)
	for entry: Dictionary in _level_bosses_cache:
		var label := "%s  [x: %d..%d, floor: %d]  (%s)" % [
			entry.get("node_name", ""),
			int(entry.get("arena_left", 0)),
			int(entry.get("arena_right", 0)),
			int(entry.get("floor_y", 0)),
			String(entry.get("boss_data_path", "")).get_file(),
		]
		_level_boss_list.add_item(label)


func _on_level_boss_selected(idx: int) -> void:
	if idx < 0 or idx >= _level_bosses_cache.size():
		return
	var e := _level_bosses_cache[idx]
	_arena_left_spin.value = float(e.get("arena_left", 1200.0))
	_arena_width_spin.value = maxf(float(e.get("arena_right", 2160.0)) - _arena_left_spin.value, 160.0)
	_trigger_offset_spin.value = maxf(float(e.get("trigger_x", _arena_left_spin.value + 160.0)) - _arena_left_spin.value, 16.0)
	_floor_y_spin.value = float(e.get("floor_y", 150.0))


func _on_place_in_level() -> void:
	if _current_boss == null:
		return
	var level_path := _selected_level_path()
	if level_path == "":
		_set_status("Select a target level first.")
		return
	if _current_path == "":
		_on_save_boss()
		if _current_path == "":
			return
	var res := BossCatalogue.place_boss_in_level(level_path, _current_path, {
		"arena_left": _arena_left_spin.value,
		"arena_width": _arena_width_spin.value,
		"trigger_offset": _trigger_offset_spin.value,
		"floor_y": _floor_y_spin.value,
	})
	if not res.get("ok", false):
		_set_status("Placement failed: %s" % res.get("error", ""))
		return
	if Engine.is_editor_hint():
		EditorInterface.get_resource_filesystem().scan()
	_refresh_level_bosses()
	_set_status("Placed '%s' in %s." % [res.get("node_name", ""), level_path.get_file()])


func _on_load_placed_boss() -> void:
	var sel := _level_boss_list.get_selected_items()
	if sel.is_empty():
		return
	var e := _level_bosses_cache[sel[0]]
	var bpath := String(e.get("boss_data_path", ""))
	if bpath == "":
		return
	for i in _boss_picker.item_count:
		if String(_boss_picker.get_item_metadata(i)) == bpath:
			_boss_picker.select(i)
			_load_boss_by_index(i)
			return


func _on_remove_from_level() -> void:
	var sel := _level_boss_list.get_selected_items()
	var level_path := _selected_level_path()
	if sel.is_empty() or level_path == "":
		return
	var node_name := String(_level_bosses_cache[sel[0]].get("node_name", ""))
	var res := BossCatalogue.remove_boss_from_level(level_path, node_name)
	if not res.get("ok", false):
		_set_status("Remove failed: %s" % res.get("error", ""))
		return
	_refresh_level_bosses()
	_set_status("Removed '%s' from %s." % [node_name, level_path.get_file()])


func _on_open_level() -> void:
	var level_path := _selected_level_path()
	if level_path != "" and Engine.is_editor_hint():
		EditorInterface.open_scene_from_path(level_path)


# ------------------------------------------------------------------ Sprite Sheet & Preview

func _on_sheet_picked(idx: int) -> void:
	if _suppress_signals or idx <= 0:
		return
	var path := String(_sheet_picker.get_item_metadata(idx))
	_apply_sheet_path(path)


func _on_browse_json() -> void:
	_file_dialog_mode = "json"
	_file_dialog.clear_filters()
	_file_dialog.add_filter("*.json", "Sprite Sheet anims.json")
	_file_dialog.popup_centered_ratio(0.6)


func _on_browse_png() -> void:
	_file_dialog_mode = "png"
	_file_dialog.clear_filters()
	_file_dialog.add_filter("*.png", "Sprite Sheet PNG")
	_file_dialog.popup_centered_ratio(0.6)


func _on_file_dialog_selected(path: String) -> void:
	if _file_dialog_mode == "json":
		_apply_sheet_path(path)
	elif _file_dialog_mode == "png":
		var json_path := path.get_base_dir().path_join("anims.json")
		_sheet_path_edit.text = json_path
		_png_file_edit.text = path.get_file()
		if _current_boss:
			_current_boss.sprite_sheet = json_path
		if FileAccess.file_exists(json_path):
			_load_sheet_spec(json_path)
		else:
			_sheet_spec = {
				"id": String(_current_boss.id) if _current_boss else "custom_boss",
				"sheet": path.get_file(),
				"density": 1,
				"cell_w": int(_cell_w_spin.value),
				"cell_h": int(_cell_h_spin.value),
				"anchor_x": int(_anchor_x_spin.value),
				"anchor_y": int(_anchor_y_spin.value),
				"animations": [{"name": "idle", "row": 0, "frames": 4, "fps": 6.0, "loop": true}],
			}
			_populate_sheet_spec_ui()
		_set_status("Selected PNG %s — edit rows and click 'Save anims.json'." % path.get_file())


func _apply_sheet_path(path: String) -> void:
	_sheet_path_edit.text = path
	if _current_boss:
		_current_boss.sprite_sheet = path
	_load_sheet_spec(path)
	_refresh_move_anim_dropdown()
	_reload_preview_sprite()


func _load_sheet_spec(json_path: String) -> void:
	_sheet_spec = BossSheetBuilder.read_anims_json(json_path)
	if _sheet_spec.is_empty():
		_sheet_spec = {
			"id": String(_current_boss.id) if _current_boss else "custom_boss",
			"sheet": "sheet.png",
			"density": 1,
			"cell_w": 64,
			"cell_h": 64,
			"anchor_x": 32,
			"anchor_y": 60,
			"animations": [],
		}
	_populate_sheet_spec_ui()


func _populate_sheet_spec_ui() -> void:
	_suppress_signals = true
	_png_file_edit.text = String(_sheet_spec.get("sheet", "sheet.png"))
	_density_spin.value = int(_sheet_spec.get("density", 1))
	_cell_w_spin.value = int(_sheet_spec.get("cell_w", 64))
	_cell_h_spin.value = int(_sheet_spec.get("cell_h", 64))
	_anchor_x_spin.value = int(_sheet_spec.get("anchor_x", 32))
	_anchor_y_spin.value = int(_sheet_spec.get("anchor_y", 60))
	_anim_list.clear()
	var rows: Array = _sheet_spec.get("animations", [])
	for r: Dictionary in rows:
		_anim_list.add_item("Row %d: %s (%d fr @ %.1f fps%s)" % [
			int(r.get("row", 0)),
			String(r.get("name", "")),
			int(r.get("frames", 1)),
			float(r.get("fps", 8.0)),
			", loop" if bool(r.get("loop", false)) else "",
		])
	_suppress_signals = false


func _on_anim_row_selected(idx: int) -> void:
	var rows: Array = _sheet_spec.get("animations", [])
	if idx < 0 or idx >= rows.size():
		return
	_selected_anim_idx = idx
	var r: Dictionary = rows[idx]
	_anim_name_edit.text = String(r.get("name", ""))
	_anim_row_spin.value = int(r.get("row", 0))
	_anim_frames_spin.value = int(r.get("frames", 1))
	_anim_fps_spin.value = float(r.get("fps", 8.0))
	_anim_loop_check.button_pressed = bool(r.get("loop", false))
	_play_preview_anim(StringName(_anim_name_edit.text))


func _on_anim_row_upsert() -> void:
	var anim_name := _anim_name_edit.text.strip_edges()
	if anim_name == "":
		_set_status("Enter an animation name first.")
		return
	var rows: Array = _sheet_spec.get("animations", [])
	var entry := {
		"name": anim_name,
		"row": int(_anim_row_spin.value),
		"frames": int(_anim_frames_spin.value),
		"fps": _anim_fps_spin.value,
		"loop": _anim_loop_check.button_pressed,
	}
	var updated := false
	for i in rows.size():
		if String(rows[i].get("name", "")) == anim_name:
			rows[i] = entry
			updated = true
			break
	if not updated:
		rows.append(entry)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["row"]) < int(b["row"]))
	_sheet_spec["animations"] = rows
	_populate_sheet_spec_ui()


func _on_anim_row_remove() -> void:
	var rows: Array = _sheet_spec.get("animations", [])
	if _selected_anim_idx < 0 or _selected_anim_idx >= rows.size():
		return
	rows.remove_at(_selected_anim_idx)
	_selected_anim_idx = -1
	_sheet_spec["animations"] = rows
	_populate_sheet_spec_ui()


func _on_save_anims_json() -> void:
	var json_path := _sheet_path_edit.text.strip_edges()
	var spec := {
		"id": String(_current_boss.id) if _current_boss else "custom_boss",
		"sheet": _png_file_edit.text.strip_edges(),
		"density": int(_density_spin.value),
		"cell_w": int(_cell_w_spin.value),
		"cell_h": int(_cell_h_spin.value),
		"anchor_x": int(_anchor_x_spin.value),
		"anchor_y": int(_anchor_y_spin.value),
		"animations": _sheet_spec.get("animations", []),
	}
	var res := BossSheetBuilder.write_anims_json(json_path, spec)
	if not res.get("ok", false):
		_set_status("Sheet save failed: %s" % res.get("error", ""))
		return
	if _current_boss:
		_current_boss.sprite_sheet = json_path
	if Engine.is_editor_hint():
		EditorInterface.get_resource_filesystem().scan()
	_refresh_move_anim_dropdown()
	_reload_preview_sprite()
	_set_status("Saved %s" % json_path)


func _reload_preview_sprite() -> void:
	if not is_instance_valid(_preview_sprite) or _current_boss == null:
		return
	if _current_boss.sprite_sheet == "" or not FileAccess.file_exists(_current_boss.sprite_sheet):
		_preview_sprite.sprite_frames = null
		return
	var sheet := SpriteSheet.load_sheet(_current_boss.sprite_sheet)
	if sheet:
		sheet.apply_to(_preview_sprite)
		_preview_sprite.self_modulate = _current_boss.tint
		if sheet.frames.has_animation(&"idle"):
			_preview_sprite.play(&"idle")
		elif sheet.frames.get_animation_names().size() > 0:
			_preview_sprite.play(sheet.frames.get_animation_names()[0])
	_redraw_preview_overlay()


func _play_preview_anim(anim: StringName) -> void:
	if is_instance_valid(_preview_sprite) and _preview_sprite.sprite_frames \
			and _preview_sprite.sprite_frames.has_animation(anim):
		_preview_sprite.play(anim)


func _update_preview_transform() -> void:
	if is_instance_valid(_preview_sprite) and _preview_sprite.get_parent() is Node2D:
		var z := _preview_zoom_spin.value if _preview_zoom_spin else 2.0
		(_preview_sprite.get_parent() as Node2D).scale = Vector2(z, z)


func _redraw_preview_overlay() -> void:
	if is_instance_valid(_preview_overlay):
		_preview_overlay.queue_redraw()


func _on_draw_preview_overlay() -> void:
	if not is_instance_valid(_preview_overlay):
		return
	# Feet anchor crosshair
	_preview_overlay.draw_line(Vector2(-14, 0), Vector2(14, 0), Color(0.4, 0.9, 1.0, 0.8), 1.0)
	_preview_overlay.draw_line(Vector2(0, -14), Vector2(0, 6), Color(0.4, 0.9, 1.0, 0.8), 1.0)
	if not _preview_hitbox_check.button_pressed:
		return
	var mv := _selected_move()
	if mv == null or not mv.hitbox.has_area():
		return
	var col := Color(1.0, 0.25, 0.25, 0.35) if mv.unblockable else Color(1.0, 0.8, 0.2, 0.32)
	var border := Color(1.0, 0.3, 0.3, 0.95) if mv.unblockable else Color(1.0, 0.85, 0.2, 0.95)
	_preview_overlay.draw_rect(mv.hitbox, col, true)
	_preview_overlay.draw_rect(mv.hitbox, border, false, 1.5)


# ------------------------------------------------------------------ Populate & Sync

func _populate_ui_from_boss() -> void:
	if _current_boss == null:
		return
	_suppress_signals = true
	var b := _current_boss

	_id_edit.text = String(b.id)
	_name_edit.text = b.display_name
	_subtitle_edit.text = b.subtitle
	_tint_picker.color = b.tint
	_body_w_spin.value = b.body_size.x
	_body_h_spin.value = b.body_size.y
	_hurt_w_spin.value = b.hurtbox_size.x
	_hurt_h_spin.value = b.hurtbox_size.y

	_hp_spin.value = b.max_hp
	_power_spin.value = b.power
	_bite_spin.value = b.bite
	_pace_spin.value = b.pace
	_walk_spin.value = b.walk_speed
	_sight_spin.value = b.sight_range
	_close_spin.value = b.close_range
	_poise_max_spin.value = b.poise_max
	_poise_stagger_spin.value = b.poise_stagger
	_poise_wait_spin.value = b.poise_wait
	_poise_refill_spin.value = b.poise_refill
	_braced_spin.value = b.braced
	_opening_spin.value = b.opening
	_stagger_scale_spin.value = b.stagger_damage_scale
	_parry_open_spin.value = b.parry_opening
	_turns_at_spin.value = b.turns_at
	_last_stand_spin.value = b.last_stand_at
	_weak_bonus_spin.value = b.weak_bonus
	_weak_words_edit.text = b.weak_words
	_super_most_spin.value = b.super_most
	_finisher_most_spin.value = b.finisher_most

	_aegis_max_spin.value = b.aegis_max
	_aegis_front_check.button_pressed = b.aegis_front_only
	_aegis_regen_spin.value = b.aegis_regen
	_aegis_breakers_spin.value = b.aegis_breakers

	_pred_mult_spin.value = b.predictability_multiplier
	_pred_mult_slider.value = b.predictability_multiplier
	_late_swings_spin.value = b.late_swings
	_patience_spin.value = b.patience
	_patience_late_spin.value = b.patience_late
	_counter_open_spin.value = b.counter_opening

	_spawn_offset_spin.value = b.spawn_offset_x
	_select_option_by_text(_music_opt, String(b.music_track))
	_song_kick_spin.value = b.song_kicks_in
	var chorus_strs := PackedStringArray()
	for c in b.choruses:
		chorus_strs.append("%.1f" % c)
	_choruses_edit.text = ", ".join(chorus_strs)
	_meeting_edit.text = "\n".join(b.meeting)
	_weak_hint_edit.text = "\n".join(b.weakness_hint)

	_xp_spin.value = b.xp_reward
	_credit_spin.value = b.credit_reward
	_select_option_by_text(_drop_opt, String(b.drop_item))
	_salvage_edit.text = String(b.salvage)
	_salvage_chance_spin.value = b.salvage_chance
	_supply_mult_spin.value = b.supply_drop_mult

	_sheet_path_edit.text = b.sprite_sheet
	_suppress_signals = false

	_load_sheet_spec(b.sprite_sheet)
	_refresh_move_list()
	_refresh_move_ref_dropdowns()
	_refresh_move_anim_dropdown()
	_update_predictability_summary()
	_reload_preview_sprite()


func _sync_stats_to_boss() -> void:
	if _current_boss == null or _suppress_signals:
		return
	var b := _current_boss
	b.body_size = Vector2(_body_w_spin.value, _body_h_spin.value)
	b.hurtbox_size = Vector2(_hurt_w_spin.value, _hurt_h_spin.value)
	b.max_hp = int(_hp_spin.value)
	b.power = _power_spin.value
	b.bite = _bite_spin.value
	b.pace = _pace_spin.value
	b.walk_speed = _walk_spin.value
	b.sight_range = _sight_spin.value
	b.close_range = _close_spin.value
	b.poise_max = _poise_max_spin.value
	b.poise_stagger = _poise_stagger_spin.value
	b.poise_wait = _poise_wait_spin.value
	b.poise_refill = _poise_refill_spin.value
	b.braced = _braced_spin.value
	b.opening = _opening_spin.value
	b.stagger_damage_scale = _stagger_scale_spin.value
	b.parry_opening = _parry_open_spin.value
	b.turns_at = _turns_at_spin.value
	b.last_stand_at = _last_stand_spin.value
	b.weak_bonus = _weak_bonus_spin.value
	b.weak_words = _weak_words_edit.text
	b.super_most = _super_most_spin.value
	b.finisher_most = _finisher_most_spin.value

	b.aegis_max = int(_aegis_max_spin.value)
	b.aegis_front_only = _aegis_front_check.button_pressed
	b.aegis_regen = _aegis_regen_spin.value
	b.aegis_breakers = int(_aegis_breakers_spin.value)

	b.predictability_multiplier = _pred_mult_spin.value
	b.late_swings = _late_swings_spin.value
	b.patience = _patience_spin.value
	b.patience_late = _patience_late_spin.value
	b.counter_opening = _counter_open_spin.value

	b.answer_mashing = _selected_move_ref(_ans_mash_opt)
	b.answer_guarding = _selected_move_ref(_ans_guard_opt)
	b.answer_jumping = _selected_move_ref(_ans_jump_opt)
	b.punish_heal_move = _selected_move_ref(_ans_heal_opt)
	b.phase_two_move = _selected_move_ref(_phase_two_opt)

	_update_predictability_summary()


func _update_predictability_summary() -> void:
	if _current_boss == null or _pred_summary_label == null:
		return
	var mult := _current_boss.predictability_multiplier
	var eff_late := clampf(_current_boss.late_swings * mult, 0.0, 0.85) * 100.0
	var mode := "Deterministic rotation" if mult <= 0.01 else ("Standard variance" if mult <= 1.15 else "High feint & adaptation")
	_pred_summary_label.text = "Mode: %s  |  Effective late-swing chance: %.0f%%" % [mode, eff_late]


func _sync_encounter_to_boss() -> void:
	if _current_boss == null or _suppress_signals:
		return
	var b := _current_boss
	b.music_track = StringName(_music_opt.get_item_text(_music_opt.selected)) if _music_opt.selected > 0 else &""
	b.song_kicks_in = _song_kick_spin.value
	var parsed_choruses := PackedFloat32Array()
	for part in _choruses_edit.text.split(",", false):
		var trimmed := part.strip_edges()
		if trimmed.is_valid_float():
			parsed_choruses.append(trimmed.to_float())
	b.choruses = parsed_choruses
	b.meeting = _lines_from_text(_meeting_edit.text)
	b.weakness_hint = _lines_from_text(_weak_hint_edit.text)
	b.xp_reward = int(_xp_spin.value)
	b.credit_reward = int(_credit_spin.value)
	b.drop_item = StringName(_drop_opt.get_item_text(_drop_opt.selected)) if _drop_opt.selected > 0 else &""
	b.salvage = StringName(_salvage_edit.text.strip_edges())
	b.salvage_chance = _salvage_chance_spin.value
	b.supply_drop_mult = _supply_mult_spin.value


# ------------------------------------------------------------------ Moves & Specials

func _selected_move() -> BossMoveData:
	if _current_boss == null or _selected_move_idx < 0 or _selected_move_idx >= _current_boss.moves.size():
		return null
	return _current_boss.moves[_selected_move_idx]


func _refresh_move_list() -> void:
	_move_list.clear()
	if _current_boss == null:
		return
	for m in _current_boss.moves:
		if m == null:
			continue
		var tag := " [SPECIAL]" if (m.is_special or m.special_kind != BossMoveData.SpecialKind.NONE) else ""
		_move_list.add_item("%s (dmg %d)%s" % [m.id, m.damage, tag])
	if _current_boss.moves.is_empty():
		_selected_move_idx = -1
		_move_detail_box.visible = false
	else:
		_selected_move_idx = clampi(_selected_move_idx, 0, _current_boss.moves.size() - 1)
		_move_list.select(_selected_move_idx)
		_populate_move_ui()


func _refresh_move_ref_dropdowns() -> void:
	if _current_boss == null:
		return
	var ids := _current_boss.move_ids()
	var targets := [
		[_ans_mash_opt, _current_boss.answer_mashing],
		[_ans_guard_opt, _current_boss.answer_guarding],
		[_ans_jump_opt, _current_boss.answer_jumping],
		[_ans_heal_opt, _current_boss.punish_heal_move],
		[_phase_two_opt, _current_boss.phase_two_move],
	]
	_suppress_signals = true
	for pair in targets:
		var opt: OptionButton = pair[0]
		var wanted := String(pair[1])
		opt.clear()
		opt.add_item("(None)")
		for id_str in ids:
			opt.add_item(id_str)
		_select_option_by_text(opt, wanted)
	var cur := _selected_move()
	_mv_followup_opt.clear()
	_mv_followup_opt.add_item("(None)")
	for id_str in ids:
		_mv_followup_opt.add_item(id_str)
	if cur:
		_select_option_by_text(_mv_followup_opt, String(cur.follow_up_id))
	_suppress_signals = false


func _refresh_move_anim_dropdown() -> void:
	_suppress_signals = true
	_mv_anim_opt.clear()
	_mv_anim_opt.add_item("(Pick)")
	if _current_boss and _current_boss.sprite_sheet != "":
		for a in BossSheetBuilder.list_animations(_current_boss.sprite_sheet):
			_mv_anim_opt.add_item(a)
	_suppress_signals = false


func _on_move_selected(idx: int) -> void:
	_selected_move_idx = idx
	_populate_move_ui()
	var mv := _selected_move()
	if mv:
		_play_preview_anim(mv.anim)
	_redraw_preview_overlay()


func _populate_move_ui() -> void:
	var mv := _selected_move()
	_move_detail_box.visible = mv != null
	if mv == null:
		return
	_suppress_signals = true
	_mv_id_edit.text = String(mv.id)
	_mv_anim_edit.text = String(mv.anim)
	_mv_special_check.button_pressed = mv.is_special
	_mv_special_kind.select(int(mv.special_kind))
	_mv_windup_spin.value = mv.windup
	_mv_active_spin.value = mv.active
	_mv_recovery_spin.value = mv.recovery
	_mv_cooldown_spin.value = mv.cooldown
	_mv_damage_spin.value = mv.damage
	_mv_hb_x.value = mv.hitbox.position.x
	_mv_hb_y.value = mv.hitbox.position.y
	_mv_hb_w.value = mv.hitbox.size.x
	_mv_hb_h.value = mv.hitbox.size.y
	_mv_kb_x.value = mv.knockback.x
	_mv_kb_y.value = mv.knockback.y
	_mv_hitstun_spin.value = mv.hitstun
	_mv_lunge_spin.value = mv.lunge
	_mv_launches_check.button_pressed = mv.launches
	_mv_unblockable_check.button_pressed = mv.unblockable
	_mv_armour_check.button_pressed = mv.armour
	_mv_ember_spin.value = mv.ember_drain
	_mv_hitstop_spin.value = mv.hitstop
	_mv_shake_spin.value = mv.shake
	_mv_stuck_spin.value = mv.stuck
	_mv_min_range.value = mv.min_range
	_mv_max_range.value = mv.max_range
	_mv_weight_spin.value = mv.weight
	_mv_phase_spin.value = mv.phase_min
	_select_option_by_text(_mv_followup_opt, String(mv.follow_up_id))
	_mv_sp_count.value = mv.special_count
	_mv_sp_speed.value = mv.special_speed
	_mv_sp_spread.value = mv.special_spread
	_mv_sp_wait.value = mv.special_wait
	_mv_sp_color.color = mv.special_color
	_mv_sp_bonus.value = mv.special_power_bonus
	for i in _mv_sp_summon_opt.item_count:
		if String(_mv_sp_summon_opt.get_item_metadata(i)) == mv.summon_scene:
			_mv_sp_summon_opt.select(i)
			break
	_suppress_signals = false
	_update_special_visibility()


func _sync_move_from_ui() -> void:
	var mv := _selected_move()
	if mv == null or _suppress_signals:
		return
	mv.id = StringName(_mv_id_edit.text.strip_edges())
	mv.anim = StringName(_mv_anim_edit.text.strip_edges())
	mv.is_special = _mv_special_check.button_pressed
	mv.special_kind = _mv_special_kind.selected as BossMoveData.SpecialKind
	mv.windup = _mv_windup_spin.value
	mv.active = _mv_active_spin.value
	mv.recovery = _mv_recovery_spin.value
	mv.cooldown = _mv_cooldown_spin.value
	mv.damage = int(_mv_damage_spin.value)
	mv.hitbox = Rect2(_mv_hb_x.value, _mv_hb_y.value, _mv_hb_w.value, _mv_hb_h.value)
	mv.knockback = Vector2(_mv_kb_x.value, _mv_kb_y.value)
	mv.hitstun = _mv_hitstun_spin.value
	mv.lunge = _mv_lunge_spin.value
	mv.launches = _mv_launches_check.button_pressed
	mv.unblockable = _mv_unblockable_check.button_pressed
	mv.armour = _mv_armour_check.button_pressed
	mv.ember_drain = _mv_ember_spin.value
	mv.hitstop = _mv_hitstop_spin.value
	mv.shake = _mv_shake_spin.value
	mv.stuck = _mv_stuck_spin.value
	mv.min_range = _mv_min_range.value
	mv.max_range = _mv_max_range.value
	mv.weight = _mv_weight_spin.value
	mv.phase_min = int(_mv_phase_spin.value)
	mv.follow_up_id = _selected_move_ref(_mv_followup_opt)
	mv.special_count = int(_mv_sp_count.value)
	mv.special_speed = _mv_sp_speed.value
	mv.special_spread = _mv_sp_spread.value
	mv.special_wait = _mv_sp_wait.value
	mv.special_color = _mv_sp_color.color
	mv.special_power_bonus = int(_mv_sp_bonus.value)
	if _mv_sp_summon_opt.selected >= 0:
		mv.summon_scene = String(_mv_sp_summon_opt.get_item_metadata(_mv_sp_summon_opt.selected))

	# Update list label in place
	var tag := " [SPECIAL]" if (mv.is_special or mv.special_kind != BossMoveData.SpecialKind.NONE) else ""
	if _selected_move_idx >= 0 and _selected_move_idx < _move_list.item_count:
		_move_list.set_item_text(_selected_move_idx, "%s (dmg %d)%s" % [mv.id, mv.damage, tag])
	_refresh_move_ref_dropdowns()


func _update_special_visibility() -> void:
	if _mv_special_box:
		_mv_special_box.visible = _mv_special_kind.selected != int(BossMoveData.SpecialKind.NONE)


func _on_add_move(as_special: bool) -> void:
	if _current_boss == null:
		return
	var mv := BossMoveData.new()
	var n := _current_boss.moves.size() + 1
	mv.id = StringName(("special_%d" if as_special else "move_%d") % n)
	mv.anim = &"draw_cut" if as_special else &"sweep_1"
	mv.is_special = as_special
	mv.special_kind = BossMoveData.SpecialKind.PROJECTILE if as_special else BossMoveData.SpecialKind.NONE
	_current_boss.moves.append(mv)
	_selected_move_idx = _current_boss.moves.size() - 1
	_refresh_move_list()
	_refresh_move_ref_dropdowns()


func _on_duplicate_move() -> void:
	var mv := _selected_move()
	if mv == null or _current_boss == null:
		return
	var copy := mv.duplicate(true) as BossMoveData
	copy.id = StringName(String(mv.id) + "_copy")
	_current_boss.moves.append(copy)
	_selected_move_idx = _current_boss.moves.size() - 1
	_refresh_move_list()
	_refresh_move_ref_dropdowns()


func _on_reorder_move(delta_idx: int) -> void:
	if _current_boss == null or _selected_move_idx < 0:
		return
	var next_idx := _selected_move_idx + delta_idx
	if next_idx < 0 or next_idx >= _current_boss.moves.size():
		return
	var tmp := _current_boss.moves[_selected_move_idx]
	_current_boss.moves[_selected_move_idx] = _current_boss.moves[next_idx]
	_current_boss.moves[next_idx] = tmp
	_selected_move_idx = next_idx
	_refresh_move_list()


func _on_remove_move() -> void:
	if _current_boss == null or _selected_move_idx < 0 or _selected_move_idx >= _current_boss.moves.size():
		return
	_current_boss.moves.remove_at(_selected_move_idx)
	_refresh_move_list()
	_refresh_move_ref_dropdowns()


# ------------------------------------------------------------------ Helpers

func _set_status(msg: String) -> void:
	if _status_label:
		_status_label.text = msg


func _add_btn(parent: Node, label_text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = label_text
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _make_label(text_val: String) -> Label:
	var l := Label.new()
	l.text = text_val
	return l


func _make_section_label(text_val: String) -> Label:
	var l := Label.new()
	l.text = text_val
	l.add_theme_color_override(&"font_color", Color(1.0, 0.82, 0.45))
	return l


func _add_spin(parent: Node, label_text: String, min_v: float, max_v: float, step_v: float, def_v: float) -> SpinBox:
	parent.add_child(_make_label(label_text))
	var s := SpinBox.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step_v
	s.value = def_v
	s.size_flags_horizontal = SIZE_EXPAND_FILL
	parent.add_child(s)
	return s


func _add_option(parent: Node, label_text: String) -> OptionButton:
	parent.add_child(_make_label(label_text))
	var o := OptionButton.new()
	o.size_flags_horizontal = SIZE_EXPAND_FILL
	parent.add_child(o)
	return o


func _selected_move_ref(opt: OptionButton) -> StringName:
	if opt == null or opt.selected <= 0:
		return &""
	return StringName(opt.get_item_text(opt.selected))


func _select_option_by_text(opt: OptionButton, wanted: String) -> void:
	if opt == null:
		return
	if wanted == "":
		if opt.item_count > 0:
			opt.select(0)
		return
	for i in opt.item_count:
		if opt.get_item_text(i) == wanted:
			opt.select(i)
			return
	if opt.item_count > 0:
		opt.select(0)


func _lines_from_text(raw: String) -> PackedStringArray:
	var out := PackedStringArray()
	for line in raw.split("\n"):
		var t := line.strip_edges()
		if t != "":
			out.append(t)
	return out
