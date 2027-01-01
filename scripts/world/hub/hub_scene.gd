@tool
class_name HubScene
extends StoryScene
## A cutscene in the bunker. It works like any StoryScene, with two differences:
## it waits for its point in the story, and its actors are the people already
## standing in the hub (People/). Renji is played by the hero. Several can wait
## at the same spot under Scenes, oldest first: then only the newest one that's
## due plays, and nobody sits through old news.

## The point in the story it follows: a mission's id, a mark or a quest.
@export var after: StringName = &""
## Who stands somewhere else when it begins: name to pixels from the left.
@export var starts: Dictionary[String, float] = {}

## The visit that's over when this scene is, if any.
@export var ends_visit: NodePath

## Names in the script that aren't the name of the node under People/.
const NODES := {"SAKURA": ^"SakuraAtHome"}
## How far below the floor the camera may go in a scene, so that the caption box
## sits under people's feet: "@camera x 66 seconds".
const ROOM_FOR_WORDS := 80
## Where people stood when it began, to put them back if it's skipped.
var _homes := {}
var _floor := 0


func due() -> bool:
	return Party.happened(after) and not Party.has_mark(mark_id)


func _can_start(who: HeroController) -> bool:
	if not super(who) or not due() or not _hub().is_free():
		return false
	for later in get_parent().get_children().slice(get_index() + 1):
		if later is HubScene and later.due() and later.position == position:
			return false
	return true


func play(who: HeroController) -> void:
	_hub().stand_up()
	for older in get_parent().get_children().slice(0, get_index()):
		if older is HubScene and older.due() and older.position == position:
			Party.mark(older.mark_id)
	for npc: HubNpc in _hub().get_node(^"People").get_children():
		if npc.walks <= 0.0:
			_homes[npc] = npc.home_x
			npc.busy = true
	var camera := _hub().camera
	_floor = camera.limit_bottom
	camera.limit_bottom = _floor + ROOM_FOR_WORDS
	(_hub().get_node(^"Stations") as Node2D).visible = false  # no lights over their heads
	for actor in starts:
		if person(actor):
			person(actor).place(starts[actor])
	await super(who)


func release() -> void:
	for npc: HubNpc in _homes:
		npc.speak(false)
		npc.place(_homes[npc])
		npc.busy = false
	_homes.clear()
	if playing:
		var visit := get_node_or_null(ends_visit) as HubVisit
		if visit:
			visit.end()
		(_hub().get_node(^"Stations") as Node2D).visible = true
		create_tween().tween_property(_hub().camera, ^"limit_bottom", _floor, 0.0 if skipped else 0.6)
	super()


func _hub() -> SafehouseHub:
	return owner as SafehouseHub


## The person in the room by that name, or null: then it's the hero's part, or
## a voice from somewhere else.
func person(who: String) -> HubNpc:
	var npc := _hub().get_node(^"People").get_node_or_null(NODES.get(who, NodePath(who.capitalize()))) as HubNpc
	return npc if npc and npc.sprite and npc.sprite.visible else null


# ------------------------------------------------------------------ stage directions

func _walk(who: String, goal: float, speed := WALK_SPEED) -> void:
	var npc := person(who)
	if npc:
		await npc.walk_to(goal, speed, func() -> bool: return skipped or not playing)
	else:
		await super(who, goal, speed)


func _act(who: String, what: StringName) -> void:
	var npc := person(who)
	if npc:
		npc.act(what)
	else:
		super(who, what)


func _face(who: String, left: bool) -> void:
	var npc := person(who)
	if npc:
		npc.look(left)
	else:
		super(who, left)


func _speaking(who: String) -> void:
	super(who)
	var speaker := person(who)
	for npc: HubNpc in _hub().get_node(^"People").get_children():
		npc.speak(npc == speaker)
