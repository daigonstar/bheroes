@tool
class_name WardDoor
extends Interactable
## A way out of this ward into another one: a train line, a gate, a road. Press
## Up to go. It arrives at a WardDoor in the other ward, not at that ward's
## start, so put one at each end and point them at each other
## (docs/dev/ward-connections.md).
## While the way is shut (the power is off, or the other ward isn't in the game
## yet) it says the Shut Lines instead. It also stays shut until the story has
## reached the other ward, so a door never leads ahead of the city map.

## Which ward it leads to: the id of a mission in data/missions/.
@export var ward: StringName = &""
## The WardDoor to arrive at, as a path from the other stage's top node, e.g.
## Areas/Interchange/Stage/Exits/LineThree.
@export var arrive_at := ""
## Marks that must have been left before it opens, e.g. a power switch's.
@export var needs: Array[StringName] = []
## Missions that must have been cleared before it opens.
@export var needs_cleared: Array[StringName] = []
## Said when it's tried while shut. One "NAME: words" each.
@export var shut_lines := PackedStringArray()
## Said when everything is switched on but the story hasn't reached the other
## ward yet.
@export var too_soon_lines := PackedStringArray(["RENJI: Not that way. Not yet."])
## What the prompt says while it's shut.
@export var shut_prompt := "LOOK"

## A small enamel sign hung over the door, e.g. "LINE 3". Empty: none.
@export var sign := "":
	set(v):
		sign = v
		queue_redraw()

var _leaving := false


func _ready() -> void:
	super()
	add_to_group(&"ward_door")


## Whether the other ward is in the game yet.
func built() -> bool:
	return scene() != ""


## Whether it can be used right now.
func open() -> bool:
	return unlocked() and Party.ward_open(ward)


## Whether the way itself works: the power is on, the gate is cut.
func unlocked() -> bool:
	return built() and needs.all(Party.has_mark) and needs_cleared.all(func(id: StringName) -> bool: return Party.cleared_missions.has(id))


## The other ward's scene, or "" if it isn't in the game yet.
func scene() -> String:
	for m in MissionData.all():
		if m.id == ward and ResourceLoader.exists(m.scene):
			return m.scene
	return ""


func usable() -> bool:
	return not _leaving


func _use() -> void:
	StoryCaption.hush(get_tree(), true)
	if not open():
		Sfx.play(&"ui_back")
		StoryCaption.say(get_tree(), StoryCaption.for_crew(too_soon_lines if unlocked() else shut_lines))
		return
	_leaving = true
	Sfx.play(&"ui_accept")
	Saves.arrive(ward, arrive_at)
	get_tree().change_scene_to_file.call_deferred(scene())


func _draw() -> void:
	if Engine.is_editor_hint():
		_draw_sign(accent)
		super()
		return
	var c := accent if open() else Color(0.6, 0.6, 0.7)
	_draw_sign(c)
	draw_rect(Rect2(-14.0, -2.0, 28.0, 2.0), Color(c, 0.75 if _hero else 0.35))
	if _hero and usable() and not StoryScene.showing:
		draw_prompt(self, prompt if open() else shut_prompt, prompt_y(), c)


## Lit when the way is open, grey while it's shut.
func _draw_sign(c: Color) -> void:
	if sign == "":
		return
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(sign, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 22.0
	var left := roundf(-w * 0.5)
	for x: float in [left + 6.0, -left - 7.0]:
		draw_rect(Rect2(x, -132, 1, 10), Color(0.3, 0.3, 0.38))
	draw_rect(Rect2(left - 1, -123, w + 2, 15), Color(0.05, 0.05, 0.1))
	draw_rect(Rect2(left, -122, w, 13), Color(0.12, 0.13, 0.22))
	draw_rect(Rect2(left, -122, 12, 13), c)
	draw_string(font, Vector2(left + 16, -112), sign, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.94, 0.94, 1.0) if c == accent else Color(0.6, 0.6, 0.7))
