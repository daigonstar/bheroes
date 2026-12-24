@tool
class_name CrossingBroadcast
extends MemoryScene
## What the crew sends out, and what Voss makes of it, seen from the crossing.
## It uses MemoryScene because it is the same trick: the camera goes somewhere
## else, people act, and it comes back. From here on the screens and the crowd
## stay changed (CityCentreLevel.show_aftermath).

@export var footage := PackedStringArray()
@export var address := PackedStringArray()
@export var crowd_turns := PackedStringArray()
@export var one_of_them := PackedStringArray()

## How high the camera ends up, once it has come down from the screens.
@export var street_y := -90.0

const STUDENT := "res://assets/npcs/centre_crowd_12/anims.json"


## Once. But if the game was closed halfway through, it can be sent again.
func usable() -> bool:
	if Engine.is_editor_hint() or not super():
		return false
	var level := _level as CityCentreLevel
	return not Party.has_mark(mark_id) or (level.demo_end != null and not level.finished())


func _process(delta: float) -> void:
	if not Engine.is_editor_hint() and not playing and not usable():
		return
	super(delta)


func _play_out() -> void:
	var level := _level as CityCentreLevel
	level.screens().show_adverts()
	for crowd: Crowd in get_tree().get_nodes_in_group(Crowd.GROUP):
		crowd.mood = Crowd.Mood.BUSY
	await fade(0.0, 1.0)
	await wait(1.6)
	Sfx.play(&"overcharge")
	level.screens().show_picture(&"screen_truth")
	await wait(0.7)
	for crowd: Crowd in get_tree().get_nodes_in_group(Crowd.GROUP):
		crowd.mood = Crowd.Mood.WATCHING
	await wait(1.2)
	await say(footage)
	await wait(1.0)
	level.screens().show_picture(&"screen_voss")
	Sfx.play(&"ui_accept")
	await wait(1.0)
	await say(address)
	level.show_aftermath()
	await wait(0.8)
	# The camera comes down off the screens to the street.
	var down := create_tween()
	down.tween_property(_stage, ^"position:y", street_y, 0.1 if _skip else 2.2).set_trans(Tween.TRANS_SINE)
	await say(crowd_turns)
	var student := actor(STUDENT, -34, &"look")
	student.position.y = -street_y
	student.modulate.a = 0.0
	create_tween().tween_property(student, ^"modulate:a", 1.0, 0.1 if _skip else 0.8)
	# The picture may be a single frame, so let them breathe.
	var breath := student.create_tween().set_loops()
	breath.tween_property(student, ^"scale:y", student.scale.y * 1.012, 1.6).set_trans(Tween.TRANS_SINE)
	breath.tween_property(student, ^"scale:y", student.scale.y, 1.6).set_trans(Tween.TRANS_SINE)
	await wait(1.4)
	await say(one_of_them)
	await wait(1.0)


func play(skip := false) -> void:
	await super(skip)
	(_level as CityCentreLevel).show_aftermath()  # however much of it was skipped
