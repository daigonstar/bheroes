@tool
class_name Ward3Level
extends CinderWardLevel
## Ward-3 (Chapter 5, "The Stopped Hour"): the barrier, Brick Avenue, Intake
## Square, and the Time Scar with Chrono on the far side of it. Everything a
## stage does comes from CinderWardLevel. This adds the people standing in the
## street and the Scar's emerald light on the characters' edges. Place and edit
## things in scenes/levels/ward3.tscn (docs/dev/ward3.md).

const SCAR_RIM := Color(0.52, 0.92, 0.78, 0.84)


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	for person in $People.get_children():
		if person is HubNpc:
			person.build($Set3D/Ward)


func _set_rim(node: Node) -> void:
	var spr := node.get("sprite") as CanvasItem
	if spr and spr.material is ShaderMaterial:
		(spr.material as ShaderMaterial).set_shader_parameter(&"rim_color", SCAR_RIM)
