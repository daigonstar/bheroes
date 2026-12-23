@tool
class_name RestBench
extends Interactable
## A bench to sit down on: everyone is back to full health and the game saves.

@export var lines := PackedStringArray()


func _use() -> void:
	StoryCaption.hush(get_tree())
	Party.restore_hp()
	Saves.request()
	Sfx.play(&"ui_accept")
	StoryCaption.say(get_tree(), lines)
