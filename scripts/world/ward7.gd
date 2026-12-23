@tool
class_name Ward7Level
extends CinderWardLevel
## Ward-7 (Chapter 2): tenement rooftops, the crane crossing, the old
## slaughterhouse and the Red Circuit's relay tower. Everything a stage does
## comes from CinderWardLevel; this only warms up the light on the characters'
## edges to match the red sky. Place and edit things in
## scenes/levels/ward7.tscn (docs/dev/stage-editing.md).

const RED_RIM := Color(1.0, 0.62, 0.5, 0.85)


func _set_rim(node: Node) -> void:
	var spr := node.get("sprite") as CanvasItem
	if spr and spr.material is ShaderMaterial:
		(spr.material as ShaderMaterial).set_shader_parameter(&"rim_color", RED_RIM)

