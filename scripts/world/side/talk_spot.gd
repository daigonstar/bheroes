@tool
class_name TalkSpot
extends Interactable
## Someone to chat with who has no side quest. Stand it on the person and
## write what they say, one "NAME: line" each. They say it again every time.

@export var lines := PackedStringArray()


func _use() -> void:
	StoryCaption.hush(get_tree(), true)
	StoryCaption.say(get_tree(), StoryCaption.for_crew(lines))
