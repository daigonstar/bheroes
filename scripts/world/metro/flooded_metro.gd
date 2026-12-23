@tool
class_name FloodedMetroLevel
extends CinderWardLevel
## The flooded metro (Chapter 3, "The Glass Choir"): the station hall, the
## drowned platform, the Choir's tunnel and the server hall, down to the Loom
## shrine. Everything a stage does comes from CinderWardLevel. This adds the
## people kneeling in the main route and a violet edge light on the characters.
## Place and edit things in scenes/levels/flooded_metro.tscn (docs/dev/metro.md).

const SHRINE_RIM := Color(0.76, 0.66, 1.0, 0.85)


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	for person in $People.get_children():
		if person is HubNpc:
			person.build($Set3D/Ward)
	if boss:
		boss.beaten.connect(scatter)
	if Party.has_mark(&"metro_choir_broken"):
		scatter()


## With the shrine broken nobody kneels here any more.
func scatter() -> void:
	for person in $People.get_children():
		if person is HubNpc and person.sprite:
			person.sprite.visible = false


func _set_rim(node: Node) -> void:
	var spr := node.get("sprite") as CanvasItem
	if spr and spr.material is ShaderMaterial:
		(spr.material as ShaderMaterial).set_shader_parameter(&"rim_color", SHRINE_RIM)
