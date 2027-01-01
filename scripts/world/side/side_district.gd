@tool
class_name SideDistrict
extends Node2D
## The root of a scene full of side areas, put inside a stage scene as one
## node. It is built like a stage (docs/dev/side-quests.md):
##   Level/              SolidBlock nodes: floors, walls, platforms
##   Stage/Areas/        SideArea boxes, one per place
##   Stage/Doors, Stage/Lore, Stage/Ambushes, Stage/Checkpoints ...
##   Set3D/              a Ps1Set with the 3D model Blender built
## Saving the scene writes layout_path, which blender_script builds the 3D
## model from. Keep everything far below the stage (y above 2000) so the two
## never touch; the stage shows this scene's 3D only while the hero is in it.

@export_file("*.json") var layout_path := ""
@export_file("*.py") var blender_script := ""
@export var px_per_metre := 40.0
## Tick this for a street in the rain: its lights shine on the road below the kerb.
@export var wet_road := false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group(&"side_district")
	var lights := HubLights.new()
	lights.name = "Lights2D"
	lights.wet_road = wet_road
	lights.x_start = -100000.0
	lights.x_end = 100000.0
	for node in find_children("*", "Node3D", true, false):
		if node is Ps1Set:
			lights.lamps.append_array((node as Ps1Set).lamps)
	add_child(lights)
	move_child(lights, 0)
	set_shown(false)


## Shows or hides the 3D model and 2D lights. Hidden, they cost nothing to draw.
func set_shown(on: bool) -> void:
	var set_3d := get_node_or_null(^"Set3D") as Node3D
	if set_3d:
		set_3d.visible = on
	var lights := get_node_or_null(^"Lights2D") as CanvasItem
	if lights:
		lights.visible = on


## Every node of one of the stage types in here, e.g. all SolidBlocks.
func parts(folder: NodePath) -> Array[Node]:
	var node := get_node_or_null(folder)
	return node.get_children() if node else ([] as Array[Node])
