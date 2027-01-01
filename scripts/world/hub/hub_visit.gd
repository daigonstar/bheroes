@tool
class_name HubVisit
extends Node
## Somebody who doesn't live in the bunker, but drops in. The first time is a
## cutscene that's sure to happen (First Scene); after that they turn up on
## some visits and not on others, sitting with a friend at the noodle bar.
##
## What they say when you talk to them is the Talks list: each visit picks the
## newest one not heard yet, and once they've all been heard, any of them. Every
## talk in there needs an Id of its own.

## Off or on for everybody, whatever Chance says: tests set this. -1: by chance.
static var forced := -1

## The HubScene of the first visit.
@export var first_scene: NodePath
## How often they're there after that: 0.35 is about one visit in three.
@export_range(0.0, 1.0) var chance := 0.35
@export var talks: HubTalks
## A running joke: one new one each visit, in the order written, the next time you
## talk after the visit's own talk. Tick Keep News on every one. It's left out on
## visits whose talk is Quiet.
@export var running_joke: HubTalks
@export_group("The visitor")
@export var guest: NodePath
@export var guest_station: NodePath
@export_group("Their friend")
@export var friend: NodePath
@export var friend_station: NodePath
## Where the friend sits meanwhile: pixels from the left, metres back, metres up.
@export var seat := Vector3(648, 0.5, 0.33)
@export var seat_flip := false

## What the friend and the visitor do in turn at the bar. Not when the friend's
## talk is Quiet: then they just sit.
@export var friend_routine: PackedStringArray = ["sit", "chat Ignis", "polish", "sit", "chat Ignis", "laugh"]
@export var guest_routine: PackedStringArray = ["sit", "sit", "laugh_sit"]

var on := false
var _friend_was := {}


## Called by the hub before anybody is put in the rooms.
func decide() -> void:
	var scene := get_node(first_scene) as HubScene
	on = scene.due() or (Party.has_mark(scene.mark_id) and _drops_in())
	(get_node(guest) as HubNpc).away = not on
	if not on:
		return
	var who := get_node(friend) as HubNpc
	_friend_was = {"at": who.home, "depth": who.depth, "lift": who.lift, "flip": who.flip, "routine": who.routine, "stays_put": who.stays_put}
	_sit({"at": Vector2(seat.x, 0), "depth": seat.y, "lift": seat.z, "flip": seat_flip,
		"routine": who.routine if who.quiet else friend_routine, "stays_put": true})
	(get_node(guest) as HubNpc).routine = guest_routine
	var now := HubTalks.new()
	var topic := _topic()
	if topic:
		now.talks = [topic]
	if running_joke and not (topic and topic.quiet):
		var joke := running_joke.personal_news(get_node(guest_station).name)
		if joke:
			now.talks.push_front(joke)
	(get_node(guest_station) as HubStation).talks = now


## Not while there's a cutscene waiting: the friend is needed in it.
func _drops_in() -> bool:
	for scene: HubScene in get_node(first_scene).get_parent().get_children():
		if scene.due():
			return false
	return forced == 1 or (forced == -1 and randf() < chance)


func _topic() -> HubTalk:
	var known := talks.reached()
	var fresh := known.filter(func(t: HubTalk) -> bool:
		return not Party.has_mark(HubTalks.heard_mark(get_node(guest_station).name, t)))
	if not fresh.is_empty():
		# What has just happened comes up first; otherwise in the order written.
		var latest: StringName = fresh.back().after
		return fresh.filter(func(t: HubTalk) -> bool: return t.after == latest).front()
	known = known.filter(func(t: HubTalk) -> bool: return not t.quiet)
	return known.pick_random() if not known.is_empty() else null


## They've gone, and the friend is back where they usually are.
func end() -> void:
	if not on:
		return
	on = false
	(get_node(guest) as HubNpc).away = true
	_sit(_friend_was)


## Re-rolls whether the visitor drops in (called while the screen is dark on rest).
## Respects the first-visit cutscene: Ignis never visits until after Dock 19.
func reroll() -> void:
	if on:
		end()
	decide()


func _sit(how: Dictionary) -> void:
	var who := get_node(friend) as HubNpc
	who.depth = how["depth"]
	who.lift = how["lift"]
	who.flip = how["flip"]
	who.stays_put = how["stays_put"]
	who.new_routine(how["routine"])
	var at: Vector2 = how["at"]
	who.place(at.x, at.y)
	(get_node(friend_station) as Node2D).position = at
