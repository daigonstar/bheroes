@tool
extends EditorPlugin
## Cutscene Director: adds a "Cutscenes" main-screen tab to the Godot editor
## for browsing and visually editing every cutscene in Beacon Heroes without
## touching GDScript or raw @ stage-direction syntax.

var _panel: CutsceneDirectorPanel


func _enter_tree() -> void:
	_panel = CutsceneDirectorPanel.new()
	_panel.setup(get_undo_redo())
	EditorInterface.get_editor_main_screen().add_child(_panel)
	_make_visible(false)
	EditorInterface.get_selection().selection_changed.connect(_on_selection_changed)


func _exit_tree() -> void:
	if EditorInterface.get_selection().selection_changed.is_connected(_on_selection_changed):
		EditorInterface.get_selection().selection_changed.disconnect(_on_selection_changed)
	if is_instance_valid(_panel):
		_panel.stop_audio()
		_panel.queue_free()


func _has_main_screen() -> bool:
	return true


func _make_visible(visible: bool) -> void:
	if is_instance_valid(_panel):
		_panel.visible = visible
		if not visible:
			_panel.stop_audio()


func _get_plugin_name() -> String:
	return "Cutscenes"


func _get_plugin_icon() -> Texture2D:
	return EditorInterface.get_editor_theme().get_icon(&"AnimationPlayer", &"EditorIcons")


func _on_selection_changed() -> void:
	if not is_instance_valid(_panel):
		return
	var selected := EditorInterface.get_selection().get_selected_nodes()
	if selected.size() == 1:
		_panel.inspect_node(selected[0])
