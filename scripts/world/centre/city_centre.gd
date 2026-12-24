@tool
class_name CityCentreLevel
extends CinderWardLevel
## The City Centre (Chapter 4c, "The cure"): the crossing, the Cure Clinic, the
## roofs above it and the ward behind it. Everything a stage does comes from
## CinderWardLevel. This adds the people standing in the main street, tells the
## crowd and the big screens what has happened (the "centre_broadcast" mark),
## and gives the characters a cooler edge light. Place and edit things in
## scenes/levels/city_centre.tscn (docs/dev/city-centre.md).

const CLEAN_RIM := Color(0.72, 0.86, 1.0, 0.8)
## Left once the crew's footage and Voss's answer have gone out.
const BROADCAST := &"centre_broadcast"

## The thank-you screen that ends the demo, right after the broadcast. Clear
## this once the story goes on from here: the mission then ends at the relay,
## like every other ward's.
@export var demo_end: PackedScene


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	var people := get_node_or_null(^"People")
	if people:
		for person in people.get_children():
			if person is HubNpc:
				person.build($Set3D/Ward)
	if Party.has_mark(BROADCAST):
		show_aftermath()
	if broadcast():
		broadcast().finished.connect(finish_demo)


func broadcast() -> CrossingBroadcast:
	return get_node_or_null(^"Stage/Quests/Broadcast")


## The city has turned on the crew. The mission is finished and saved before the
## thank-you comes up, so it doesn't matter how the player leaves it.
func finish_demo() -> void:
	if demo_end == null or finished():
		return
	mission_cleared = true
	Party.clear_mission(scene_file_path)
	Saves.save_now()
	add_child(demo_end.instantiate())


func finished() -> bool:
	return Party.cleared_missions.has(_mission_id())


## In the demo the broadcast ends the mission, so nobody can walk past it to
## the relay. On later visits the relay works as it does everywhere.
func _on_relay_entered(body: Node) -> void:
	if demo_end and broadcast() and not finished():
		if body == hero:
			broadcast().play()
		return
	super(body)


## The mood of the whole ward from the broadcast on: faces on the screens, and
## a crowd that stops and stares.
func show_aftermath() -> void:
	screens().show_wanted()
	for crowd: Crowd in get_tree().get_nodes_in_group(Crowd.GROUP):
		crowd.mood = Crowd.Mood.WARY


func screens() -> CityScreens:
	return $Screens


func _set_rim(node: Node) -> void:
	var spr := node.get("sprite") as CanvasItem
	if spr and spr.material is ShaderMaterial:
		(spr.material as ShaderMaterial).set_shader_parameter(&"rim_color", CLEAN_RIM)
