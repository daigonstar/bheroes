@tool
class_name HubScene
extends StoryScene
## A cutscene in the bunker. It works like any StoryScene, with two differences:
## it waits for its point in the story, and its actors are the people already
## standing in the hub (People/). Whoever the player is leading is played by
## the hero. Several live side by side under Scenes, oldest first, and only the
## newest one that's due plays: nobody sits through old news.

## The point in the story it follows: a mission's id, a mark or a quest.
@export var after: StringName = &""
## Who stands somewhere else when it begins: name to pixels from the left.
@export var starts: Dictionary[String, float] = {}

## Names in the script that aren't the name of the node under People/.
const NODES := {"RENJI": ^"RenjiAtHome", "SAKURA": ^"SakuraAtHome"}
## Where people stood when it began, to put them back if it's skipped.
var _homes := {}


func due() -> bool:
	return Party.happened(after) and not Party.has_mark(mark_id)


func _can_start(who: HeroController) -> bool:
	if not super(who) or not due() or not _hub().is_free():
		return false
	for later in get_parent().get_children().slice(get_index() + 1):
		if later is HubScene and later.due():
			return false
	return true


func play(who: HeroController) -> void:
	for older in get_parent().get_children().slice(0, get_index()):
		if older is HubScene and older.due():
			Party.mark(older.mark_id)
	for npc: HubNpc in _hub().get_node(^"People").get_children():
		if npc.walks <= 0.0:
			_homes[npc] = npc.position.x
	for actor in starts:
		if person(actor):
			person(actor).place(starts[actor])
	await super(who)


func release() -> void:
	for npc: HubNpc in _homes:
		npc.speak(false)
		npc.look(npc.flip)
		npc.place(_homes[npc])
	_homes.clear()
	super()


func _hub() -> SafehouseHub:
	return owner as SafehouseHub


## The person in the room by that name, or null: then it's the hero's part, or
## a voice from somewhere else.
func person(who: String) -> HubNpc:
	var npc := _hub().get_node(^"People").get_node_or_null(NODES.get(who, NodePath(who.capitalize()))) as HubNpc
	return npc if npc and npc.sprite and npc.sprite.visible else null
