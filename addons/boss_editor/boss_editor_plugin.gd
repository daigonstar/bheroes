@tool
extends EditorPlugin
## Boss Editor plugin: adds a dedicated "Bosses" workspace tab and a
## Project > Tools > "Open Boss Editor" menu item for creating bosses,
## attaching/building sprite sheets, editing moves/specials/predictability,
## and placing bosses into levels.

const PANEL_SCRIPT := preload("res://addons/boss_editor/boss_editor_panel.gd")

var _panel: Control


func _enter_tree() -> void:
	_panel = PANEL_SCRIPT.new()
	_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	EditorInterface.get_editor_main_screen().add_child(_panel)
	_make_visible(false)
	add_tool_menu_item("Open Boss Editor", _open_boss_editor)


func _exit_tree() -> void:
	remove_tool_menu_item("Open Boss Editor")
	if is_instance_valid(_panel):
		_panel.queue_free()
		_panel = null


func _has_main_screen() -> bool:
	return true


func _make_visible(visible: bool) -> void:
	if is_instance_valid(_panel):
		_panel.visible = visible
		if visible and _panel.has_method("refresh_catalogue"):
			_panel.call("refresh_catalogue")


func _get_plugin_name() -> String:
	return "Bosses"


func _get_plugin_icon() -> Texture2D:
	return EditorInterface.get_editor_theme().get_icon(&"Skeleton2D", &"EditorIcons")


func _open_boss_editor() -> void:
	EditorInterface.set_main_screen_editor("Bosses")
