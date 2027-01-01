@tool
extends EditorPlugin
## Registers the main-screen Studio tab and the 2D Stage Palette dock.

const StudioPanelScript := preload("res://addons/creator_studio/studio_panel.gd")
const StagePaletteScript := preload("res://addons/creator_studio/stage_palette_dock.gd")

var _panel: Control
var _palette: Control
var _loaded_once := false


func _enter_tree() -> void:
	_panel = StudioPanelScript.new()
	_panel.visible = false
	EditorInterface.get_editor_main_screen().add_child(_panel)

	_palette = StagePaletteScript.new()
	_palette.undo_redo = get_undo_redo()
	add_control_to_dock(DOCK_SLOT_LEFT_BR, _palette)


func _exit_tree() -> void:
	if is_instance_valid(_panel):
		_panel.queue_free()
		_panel = null
	if is_instance_valid(_palette):
		remove_control_from_docks(_palette)
		_palette.queue_free()
		_palette = null


func _has_main_screen() -> bool:
	return true


func _make_visible(visible: bool) -> void:
	if not is_instance_valid(_panel):
		return
	_panel.visible = visible
	if visible and not _loaded_once:
		_loaded_once = true
		_panel.refresh_current()


func _get_plugin_name() -> String:
	return "Studio"


func _get_plugin_icon() -> Texture2D:
	return EditorInterface.get_editor_theme().get_icon(&"Tools", &"EditorIcons")
