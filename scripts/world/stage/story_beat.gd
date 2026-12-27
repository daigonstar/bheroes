@tool
class_name StoryBeat
extends Node2D
## A short exchange that plays while you keep control. The first time the hero
## walks past this node, its lines show one after another in the caption box
## (scripts/ui/story_caption.gd). Write each line as "NAME: what they say", or
## "NAME (COMM): ..." for somebody on the radio.
##
## The talk waits for a fight to end, and everything said can be read again in
## the pause menu's Comms page. Each exchange is heard once per game.

@export var lines := PackedStringArray():
	set(v):
		lines = v
		queue_redraw()
## Only plays when the hero is within this many pixels above or below.
@export var y_range := 200.0
## Only plays this many pixels past the node, for places you can walk into from
## either end. 0 means any distance.
@export var x_range := 0.0
@export_group("When")
## Only once this mark is there / only while this one isn't (Party.mark).
@export var needs_mark: StringName = &""
@export var until_mark: StringName = &""
## For talk about a fight or job that a Courier Board contract counts: its mark.
## Waits until the job is open (Party.objective_open).
@export var about_job: StringName = &""
## Only on a return visit, once the stage's mission is finished.
@export var return_visit := false
## Talk on a stage's main route stops once its mission is finished: nobody
## points out the relay you already took. Tick this for talk that should go on.
@export var after_clear := false

var done := false


func _ready() -> void:
	visible = Engine.is_editor_hint()
	if not Engine.is_editor_hint():
		var over := mission_over(self)
		done = Party.has_mark(talk_id()) or (over and not after_clear and not return_visit) or (return_visit and not over)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or done:
		return
	if (needs_mark != &"" and not Party.has_mark(needs_mark)) or (until_mark != &"" and Party.has_mark(until_mark)):
		return
	if not Party.objective_open(about_job):
		return
	var hero := get_tree().get_first_node_in_group(&"hero") as Node2D
	if hero and reached_from(hero.global_position):
		play()


## Would a hero standing here set it off?
func reached_from(at: Vector2) -> bool:
	return at.x >= global_position.x and absf(at.y - global_position.y) < y_range \
			and (x_range <= 0.0 or at.x < global_position.x + x_range)


func play() -> void:
	done = true
	Party.mark(talk_id())
	StoryCaption.chat(get_tree(), lines)


## What saves remember it by: the scene it's placed in and its name there.
func talk_id() -> StringName:
	var place := owner.scene_file_path.get_file().get_basename() if owner else ""
	return StringName("talk/%s/%s" % [place, name])


## Is this on the main route of a stage whose mission is already finished?
static func mission_over(node: Node) -> bool:
	var level := node.owner as CinderWardLevel
	if level == null:
		return false
	for m in MissionData.all():
		if m.scene == level.scene_file_path:
			return Party.cleared_missions.has(m.id)
	return false


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var c := Color(1.0, 0.75, 0.88)
	draw_line(Vector2(0, -100), Vector2(0, 8), c, 1.0)
	StageDraw.label(self, Vector2(4, -90), "%s: %s" % [name, lines[0] if lines.size() else "(no lines)"], c)
