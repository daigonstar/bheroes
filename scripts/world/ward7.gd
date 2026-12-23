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


## The districts under the rooftops are their own scenes (scenes/areas/ward7_*),
## drawn from y = 0 and dropped under Areas far below the stage. Their 3D and
## their people have to move down with them.
func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	for district: SideDistrict in get_tree().get_nodes_in_group(&"side_district"):
		var set_3d := district.get_node(^"Set3D") as Node3D
		set_3d.position = Vector3(district.global_position.x, -district.global_position.y, 0.0) / px_per_metre
		for person in district.parts(^"People"):
			if person is HubNpc:
				person.build(set_3d)
