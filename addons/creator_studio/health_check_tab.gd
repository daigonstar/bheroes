@tool
extends VBoxContainer
## One-Click Game Health Check: runs the project's headless Godot tests in a
## background thread and displays plain-English pass/fail results.

const QUICK_TESTS := [
	"res://tests/dialogue_editor_test.tscn",
	"res://tests/creator_studio_test.tscn",
	"res://tests/story_test.tscn",
	"res://tests/connections_test.tscn",
	"res://tests/hub_test.tscn",
	"res://tests/save_test.tscn",
]

const COLOR_OK := Color(0.45, 0.85, 0.55)
const COLOR_WARN := Color(1.0, 0.45, 0.38)
const COLOR_MUTED := Color(0.68, 0.68, 0.74)

var _running := false
var _results_list: ItemList
var _details_box: TextEdit
var _status_lbl: Label
var _quick_btn: Button
var _selected_btn: Button
var _test_paths: Array[String] = []
var _logs := {}


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build_ui()


func refresh() -> void:
	_test_paths = StudioData.list_test_scenes()
	_rebuild_list()


func _build_ui() -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 6)
	add_child(bar)

	_quick_btn = Button.new()
	_quick_btn.text = "Run Quick Health Check"
	_quick_btn.pressed.connect(_run_quick)
	bar.add_child(_quick_btn)

	_selected_btn = Button.new()
	_selected_btn.text = "Run Selected Check"
	_selected_btn.pressed.connect(_run_selected)
	bar.add_child(_selected_btn)

	var ref_btn := Button.new()
	ref_btn.text = "Refresh List"
	ref_btn.pressed.connect(refresh)
	bar.add_child(ref_btn)

	var split := HSplitContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.split_offset = 300
	add_child(split)

	_results_list = ItemList.new()
	_results_list.custom_minimum_size = Vector2(240, 0)
	_results_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_results_list.item_selected.connect(_on_selected)
	split.add_child(_results_list)

	_details_box = TextEdit.new()
	_details_box.editable = false
	_details_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_details_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_details_box.placeholder_text = "Click 'Run Quick Health Check' to verify dialogue, doors, quests, hub and saves."
	split.add_child(_details_box)

	_status_lbl = Label.new()
	_status_lbl.add_theme_color_override(&"font_color", COLOR_MUTED)
	add_child(_status_lbl)


func _rebuild_list() -> void:
	_results_list.clear()
	for p in _test_paths:
		var badge := "[  ] "
		if _logs.has(p):
			badge = "[PASS] " if _logs[p].ok else "[FAIL] "
		_results_list.add_item(badge + p.get_file().get_basename())
		if _logs.has(p):
			_results_list.set_item_custom_fg_color(_results_list.item_count - 1, COLOR_OK if _logs[p].ok else COLOR_WARN)


func _on_selected(idx: int) -> void:
	if idx < 0 or idx >= _test_paths.size():
		return
	var p := _test_paths[idx]
	if _logs.has(p):
		_details_box.text = _logs[p].output
	else:
		_details_box.text = "Not run yet: %s" % p


func _run_quick() -> void:
	var to_run: Array[String] = []
	for p: String in QUICK_TESTS:
		if FileAccess.file_exists(p):
			to_run.append(p)
	_start_batch(to_run)


func _run_selected() -> void:
	var sel := _results_list.get_selected_items()
	if sel.is_empty():
		_set_status("Select a check from the list first.", true)
		return
	_start_batch([_test_paths[sel[0]]])


func _start_batch(paths: Array[String]) -> void:
	if _running or paths.is_empty():
		return
	_running = true
	_quick_btn.disabled = true
	_selected_btn.disabled = true
	_set_status("Running %d check(s)..." % paths.size(), false)

	var godot_bin := OS.get_executable_path()
	var project_dir := ProjectSettings.globalize_path("res://")
	var thread := Thread.new()
	thread.start(func() -> void:
		var results := {}
		for p in paths:
			var out := []
			var code := OS.execute(godot_bin, ["--headless", "--path", project_dir, p], out, true)
			results[p] = {"ok": code == 0, "output": "\n".join(out)}
		_on_batch_done.call_deferred(results, thread))


func _on_batch_done(results: Dictionary, thread: Thread) -> void:
	thread.wait_to_finish()
	_running = false
	_quick_btn.disabled = false
	_selected_btn.disabled = false
	var passed := 0
	var failed := 0
	for p: String in results:
		_logs[p] = results[p]
		if results[p].ok:
			passed += 1
		else:
			failed += 1
	_rebuild_list()
	if not results.is_empty():
		var first_key: String = results.keys()[0]
		_details_box.text = results[first_key].output
	_set_status("Health check finished: %d passed, %d failed." % [passed, failed], failed > 0)


func _set_status(msg: String, is_err: bool) -> void:
	_status_lbl.text = msg
	_status_lbl.add_theme_color_override(&"font_color", COLOR_WARN if is_err else COLOR_OK)
