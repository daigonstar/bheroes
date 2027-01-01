@tool
class_name QuestGiver
extends Interactable
## Someone (or something) that gives a side quest, reminds you of it and
## finishes it. Stand it on the person and pick their Quest. Lines are written
## "NAME: what they say", like a StoryBeat, and show while you keep control.

## The id of the quest in data/quests/.
@export var quest_id: StringName = &""
## Said the first time. Starts the quest.
@export var offer := PackedStringArray()
## Said while there are still steps to do.
@export var remind := PackedStringArray()
## Said instead of Remind when only the ward's relay is left: the Hollow nearly
## wakes, and slips back. The quest's last step then Needs the ward's id.
@export var held := PackedStringArray()
## Said when every step is done. Finishes the quest and gives the reward.
@export var finish := PackedStringArray()
## Said after that.
@export var after := PackedStringArray()
## Added to Finish if this other quest has been done too, for people who know
## each other across wards.
@export var also_done: StringName = &""
@export var finish_extra := PackedStringArray()
## Only ends the quest: does nothing until every step is done. For a quest that
## starts in one place and ends in another.
@export var finish_only := false
## A mark left the first time they're spoken to, for a "talk to" step.
@export var talk_mark: StringName = &""
@export_group("If another quest wasn't done")
## When this quest isn't finished yet, the lines below replace Offer, so nobody
## talks about something that hasn't happened.
@export var follows_quest: StringName = &""
@export var offer_without := PackedStringArray()
@export_group("Hollow")
## The Hollow this quest wakes, if it's about one.
@export var hollow: NodePath
## What they say over and over once they are awake.
@export var awake_line := ""


func _ready() -> void:
	super()
	if not Engine.is_editor_hint():
		add_to_group(&"quest_giver")
		if Party.quests_done.has(quest_id):
			_wake()


func usable() -> bool:
	if not Party.quest_offered(quest_id):
		return false
	if finish_only and not Party.quests_done.has(quest_id) and not (Party.quests_active.has(quest_id) and Party.quest_ready(quest_id)):
		return false
	return not Party.quests_done.has(quest_id) or not after.is_empty()


func prompt_y() -> float:
	return -84.0 if hollow.is_empty() else -122.0  # clear of what a Hollow is saying


func _use() -> void:
	Party.mark(talk_mark)
	StoryCaption.hush(get_tree(), true)
	if Party.quests_done.has(quest_id):
		_say(after)
	elif not Party.quests_active.has(quest_id):
		Sfx.play(&"ui_accept")
		_say(offer if follows_quest == &"" or Party.quests_done.has(follows_quest) else offer_without)
		Party.start_quest(quest_id)
	elif Party.finish_quest(quest_id):
		_wake()
		_say(finish)
		if also_done != &"" and Party.quests_done.has(also_done):
			_say(finish_extra)
	else:
		_say(held if Party.only_relay_left(quest_id) and not held.is_empty() else remind)


func _say(lines: PackedStringArray) -> void:
	StoryCaption.say(get_tree(), StoryCaption.for_crew(lines))


func _wake() -> void:
	var who := get_node_or_null(hollow) as Hollow
	if who:
		who.wake(awake_line)


func _draw() -> void:
	super()
	if Engine.is_editor_hint() or _hero or not usable() or not Party.get_quest(quest_id) or Party.quests_done.has(quest_id):
		return
	# A small marker so a quest is never missed: a diamond, filled when it can be finished.
	var c := accent
	var at := Vector2(0, prompt_y() - 8.0)
	var pts := PackedVector2Array([at + Vector2(0, -6), at + Vector2(5, 0), at + Vector2(0, 6), at + Vector2(-5, 0)])
	if Party.quests_active.has(quest_id) and not Party.quest_ready(quest_id):
		c = Color(c, 0.45)
	draw_colored_polygon(pts, Color(0.05, 0.03, 0.08, 0.85))
	if Party.quest_ready(quest_id) and Party.quests_active.has(quest_id):
		draw_colored_polygon(pts, c)
	draw_polyline(pts + PackedVector2Array([pts[0]]), c, 1.0)


func _process(delta: float) -> void:
	super(delta)
	if not Engine.is_editor_hint() and Engine.get_process_frames() % 20 == 0:
		queue_redraw()
