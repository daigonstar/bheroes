@tool
class_name StoryBeat
extends Node2D
## A short exchange that plays while you keep control. The first time the hero
## walks past this node, its lines show one after another in the caption box
## (scripts/ui/story_caption.gd). Write each line as "NAME: what they say".

@export var lines := PackedStringArray():
	set(v):
		lines = v
		queue_redraw()
## Only plays when the hero is within this many pixels above or below.
@export var y_range := 200.0
## Only plays this many pixels past the node, for places you can walk into from
## either end. 0 means any distance.
@export var x_range := 0.0

var done := false


func _ready() -> void:
	visible = Engine.is_editor_hint()


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or done:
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
	StoryCaption.say(get_tree(), lines)


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var c := Color(1.0, 0.75, 0.88)
	draw_line(Vector2(0, -100), Vector2(0, 8), c, 1.0)
	StageDraw.label(self, Vector2(4, -90), "%s: %s" % [name, lines[0] if lines.size() else "(no lines)"], c)
