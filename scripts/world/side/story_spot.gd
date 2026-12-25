@tool
class_name StorySpot
extends Interactable
## Somewhere to press Up, for a script that decides what happens (see GateSteps).
## The prompt only shows while Active is on.

signal used

## Whether Up does anything here right now. The script turns it on and off.
@export var active := false:
	set(v):
		if v != active:
			active = v
			queue_redraw()


func usable() -> bool:
	return active


func _use() -> void:
	used.emit()
