class_name SafehouseTravel
extends Node
## Add one to a stage and, once its mission is cleared, it shows "UP: back to
## the bunker" and takes the party there. It also marks the mission as done on
## the city map. The stage's root needs a
## mission_cleared variable (Cinder Ward has one).

const HUB_SCENE := "res://scenes/hub/safehouse.tscn"
## Seconds after the clear before the button works, so nobody leaves by accident.
const DELAY := 1.0

var _time := 0.0
var _layer: CanvasLayer


func _process(delta: float) -> void:
	if not get_parent().get("mission_cleared"):
		return
	if _time == 0.0:
		Party.clear_mission(get_parent().scene_file_path)
	_time += delta
	if _time < DELAY:
		return
	if _layer == null and get_parent().get("next_stage") != HUB_SCENE:
		_show_prompt()
	if Input.is_action_just_pressed(&"move_up"):
		set_process(false)
		get_tree().change_scene_to_file.call_deferred(HUB_SCENE)


func _show_prompt() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 4
	_layer.add_to_group(PauseMenu.COVERED)
	add_child(_layer)
	var label := Label.new()
	label.text = ButtonMap.up_word() + "  back to the bunker"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(120, 324)  # below the clear panel
	label.size = Vector2(400, 12)
	label.add_theme_color_override(&"font_color", Color(1, 0.78, 0.5))
	label.add_theme_color_override(&"font_outline_color", Color(0.03, 0.02, 0.06))
	label.add_theme_constant_override(&"outline_size", 3)
	_layer.add_child(label)
