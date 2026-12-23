@tool
class_name Dock19Level
extends CinderWardLevel
## Dock 19 (Chapter 4): the harbour gate, the crane line, the burning quay and
## the barge with two holds, up to the duel with Ignis. Everything a stage does
## comes from CinderWardLevel; this only warms up the light on the characters'
## edges to match the fires. Place and edit things in
## scenes/levels/dock19.tscn (docs/dev/stage-editing.md).

const FIRE_RIM := Color(1.0, 0.7, 0.44, 0.85)


func _set_rim(node: Node) -> void:
	var spr := node.get("sprite") as CanvasItem
	if spr and spr.material is ShaderMaterial:
		(spr.material as ShaderMaterial).set_shader_parameter(&"rim_color", FIRE_RIM)
