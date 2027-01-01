@tool
extends VBoxContainer
## New Area Wizard: creates a ready-to-edit side-area .tscn with CameraBounds,
## a floor SolidBlock, and a return WardDoor wired to the chosen ward.

const COLOR_OK := Color(0.45, 0.85, 0.55)
const COLOR_WARN := Color(1.0, 0.5, 0.35)
const COLOR_MUTED := Color(0.68, 0.68, 0.74)

var _name_edit: LineEdit
var _ward_opt: OptionButton
var _path_preview: Label
var _status_lbl: Label


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"separation", 8)
	_build_ui()


func refresh() -> void:
	_ward_opt.clear()
	for wid in StudioData.list_ward_ids():
		_ward_opt.add_item(String(wid))
		_ward_opt.set_item_metadata(_ward_opt.item_count - 1, wid)
	_update_preview()


func _build_ui() -> void:
	var intro := Label.new()
	intro.text = "Create a clean starter side area in scenes/areas/ with camera bounds, a floor block, and a return door already wired up."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_color_override(&"font_color", COLOR_MUTED)
	add_child(intro)

	var r1 := HBoxContainer.new()
	var l1 := Label.new()
	l1.text = "Area Name"
	l1.custom_minimum_size = Vector2(140, 0)
	r1.add_child(l1)
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "e.g. Rooftop Garden"
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.text_changed.connect(func(_t: String) -> void: _update_preview())
	r1.add_child(_name_edit)
	add_child(r1)

	var r2 := HBoxContainer.new()
	var l2 := Label.new()
	l2.text = "Connected Ward"
	l2.custom_minimum_size = Vector2(140, 0)
	r2.add_child(l2)
	_ward_opt = OptionButton.new()
	_ward_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ward_opt.item_selected.connect(func(_i: int) -> void: _update_preview())
	r2.add_child(_ward_opt)
	add_child(r2)

	_path_preview = Label.new()
	_path_preview.add_theme_color_override(&"font_color", COLOR_MUTED)
	add_child(_path_preview)

	var btn := Button.new()
	btn.text = "Create & Open Side Area"
	btn.pressed.connect(_on_create)
	add_child(btn)

	_status_lbl = Label.new()
	_status_lbl.add_theme_color_override(&"font_color", COLOR_MUTED)
	add_child(_status_lbl)


func _target_path() -> String:
	var slug := StudioData.slugify(_name_edit.text)
	if slug == "":
		return ""
	return "res://scenes/areas/%s.tscn" % slug


func _update_preview() -> void:
	var p := _target_path()
	_path_preview.text = "Will create: %s" % (p if p != "" else "(enter an area name)")


func _on_create() -> void:
	var out_path := _target_path()
	if out_path == "":
		_set_status("Please enter an area name first.", true)
		return
	if FileAccess.file_exists(out_path):
		_set_status("%s already exists." % out_path, true)
		return
	var ward: StringName = StringName(_ward_opt.get_item_metadata(_ward_opt.selected)) if _ward_opt.selected >= 0 else &"cinder_ward"
	var err := StudioData.create_side_area_scene(_name_edit.text, ward, out_path)
	if err != OK:
		_set_status("Could not create area (error %d)." % err, true)
		return
	EditorInterface.get_resource_filesystem().scan()
	EditorInterface.open_scene_from_path(out_path)
	_set_status("Created and opened %s." % out_path, false)


func _set_status(msg: String, is_err: bool) -> void:
	_status_lbl.text = msg
	_status_lbl.add_theme_color_override(&"font_color", COLOR_WARN if is_err else COLOR_OK)
