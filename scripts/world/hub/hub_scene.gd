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
## Who stands somewhere else when it begins: name to x (float) or Vector2(x, y).
@export var starts: Dictionary = {}

## Who stands nearer or further from us meanwhile: name to metres back (0.5 is in
## front of the noodle bar).
@export var depths: Dictionary[String, float] = {}

## The visit that's over when this scene is, if any.
@export var ends_visit: NodePath

## Names in the script that aren't the name of the node under People/.
const NODES := {"SAKURA": ^"SakuraAtHome"}
## How far below the floor the camera may go in a scene, so that the caption box
## sits under people's feet: "@camera x 66 seconds".
const ROOM_FOR_WORDS := 80
## The direction that lets the player name Volt. Only here, as it uses the bunker's list.
const NAME_NINE := "@name_nine"
## What Sakura says about each name.
const REASONS := {
	&"volt": "Because of the lightning. And it's quick to shout.",
	&"kyu": "It means nine. So you'd get to keep your number!",
	&"rai": "It means thunder. You did sort of arrive like that.",
	&"hikari": "It means light. You lit up that whole roof!",
}
## Where people stood when it began, to put them back if it's skipped.
var _homes := {}
var _depths := {}
var _floor := 0


func due() -> bool:
	if lines.has(NAME_NINE):  # it isn't over until she has one
		return Party.happened(after) and Party.volt_name == &""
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
			_homes[npc] = npc.home
			npc.busy = true
	var camera := _hub().camera
	_floor = camera.limit_bottom
	camera.limit_bottom = _floor + ROOM_FOR_WORDS
	(_hub().get_node(^"Stations") as Node2D).visible = false  # no lights over their heads
	for actor in depths:
		if person(actor):
			_depths[person(actor)] = person(actor).depth
			person(actor).depth = depths[actor]
	for actor in starts:
		var who_npc := person(actor)
		if who_npc:
			var spot = starts[actor]
			if spot is Vector2:
				who_npc.place(spot.x, spot.y)
			else:
				who_npc.place(float(spot))
			who_npc.standing = true
	await super(who)


func release() -> void:
	for npc: HubNpc in _depths:
		npc.depth = _depths[npc]
	_depths.clear()
	for npc: HubNpc in _homes:
		npc.standing = false
		npc.speak(false)
		var h: Vector2 = _homes[npc]
		npc.place(h.x, h.y)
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

func _direct(entry: String) -> void:
	if entry == NAME_NINE:
		await _name_nine()
	else:
		await super(entry)


## The list of names. Skipping the scene doesn't skip this, and nor does backing
## out: she keeps the name for the rest of the game, so it has to be picked.
func _name_nine() -> void:
	var panel := _hub().panel
	while Party.volt_name == &"" and playing:
		panel.pick("What should she be called?", func() -> Array[Dictionary]:
			var out: Array[Dictionary] = []
			for id: StringName in Party.VOLT_NAMES:
				out.append({"text": Party.VOLT_NAMES[id], "note": REASONS[id], "action": func() -> void:
					Party.name_volt(id)
					panel.close()})
			return out, false)
		await panel.closed
	if playing and _menu:
		_menu.process_mode = Node.PROCESS_MODE_DISABLED  # closing the list woke it up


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
