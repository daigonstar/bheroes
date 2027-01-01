@tool
extends EditorPlugin
## Main-screen Dialogue tab in the Godot editor.

const DialoguePanelScript := preload("res://addons/dialogue_editor/dialogue_panel.gd")

var _panel: Control
var _loaded_once := false


func _enter_tree() -> void:
	_panel = DialoguePanelScript.new()
	_panel.visible = false
	EditorInterface.get_editor_main_screen().add_child(_panel)


func _exit_tree() -> void:
	if is_instance_valid(_panel):
		_panel.queue_free()
		_panel = null


func _has_main_screen() -> bool:
	return true


func _make_visible(visible: bool) -> void:
	if not is_instance_valid(_panel):
		return
	_panel.visible = visible
	if visible and not _loaded_once:
		_loaded_once = true
		_panel.refresh()


func _get_plugin_name() -> String:
	return "Dialogue"


func _get_plugin_icon() -> Texture2D:
	return EditorInterface.get_editor_theme().get_icon(&"RichTextLabel", &"EditorIcons")


func _save_external_data() -> void:
	if is_instance_valid(_panel) and _panel.has_unsaved_changes():
		_panel.save_current()
