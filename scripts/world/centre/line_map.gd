@tool
class_name LineMap
extends Interactable
## The old line map on the Interchange wall. It says which ways out of the city
## centre are running, by asking every WardDoor in the ward that has a Sign.


func _use() -> void:
	StoryCaption.hush(get_tree())
	var running := PackedStringArray()
	var dark := PackedStringArray()
	for door: WardDoor in get_tree().get_nodes_in_group(&"ward_door"):
		if door.sign != "":
			(running if door.open() else dark).append(door.sign.capitalize())
	StoryCaption.say(get_tree(), [
		"MAP: Lit: %s." % (", ".join(running) if running else "nothing yet"),
		"MAP: Dark: %s." % ", ".join(dark)] if dark else ["MAP: Every line is lit."])
