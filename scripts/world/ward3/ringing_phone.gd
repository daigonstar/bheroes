@tool
class_name RingingPhone
extends Node2D
## A phone box that rings while anybody is near enough to hear it, until its mark
## has been left (or a mission is over). Lantern has nobody inside Ward-3 and
## rings the boxes anyway. Put it at the foot of the phone box in the set. What
## picking it up does is up to whatever is next to it: a StoryScene, a QuestSwitch.

@export var until_mark: StringName = &""
@export var hear_from := 420.0
@export var every := 3.4

var _wait := 0.6
var _since := 99.0


func ringing() -> bool:
	return until_mark == &"" or not Party.happened(until_mark)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_since += delta
	_wait -= delta
	if _wait <= 0.0:
		_wait = every
		var hero := get_tree().get_first_node_in_group(&"hero") as Node2D
		if ringing() and not StoryScene.showing and hero and hero.global_position.distance_to(global_position) < hear_from:
			Sfx.play_at(&"phone_ring", global_position)
			_since = 0.0
	queue_redraw()


func _draw() -> void:
	if Engine.is_editor_hint():
		StageDraw.label(self, Vector2(-20, -104), "%s (rings)" % name, Color(0.42, 0.92, 1.0))
	if _since > 1.2:
		return
	for i in 3:
		var t := _since * 1.3 - i * 0.22
		if t > 0.0 and t < 1.0:
			for side: float in [-1.0, 1.0]:
				var mid := -PI / 2.0 + side * PI / 2.6
				draw_arc(Vector2(0, -58), 24.0 + t * 26.0, mid - 0.4, mid + 0.4, 8, Color(0.42, 0.92, 1.0, 0.8 * (1.0 - t)), 1.5)
