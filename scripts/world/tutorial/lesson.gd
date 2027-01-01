@tool
class_name Lesson
extends Node2D
## One control to learn: a small prompt that comes up over the hero while it's
## useful and goes away for good once they've done it. Put it under a
## LessonGuide, on the floor where it starts to be useful. The dashed line in
## the editor shows how far it reaches. Lessons higher up in the scene tree win
## when two could show at once.

## When it shows, once the hero is inside its stretch.
enum When {
	ANY_TIME,
	QUIET,  ## nobody is fighting
	SHOT_COMING,  ## a bolt is about to hit
	SWING_COMING,  ## the Enemy is winding up, close by
	SHIELD_UP,  ## the Enemy is close and its shield still holds
	ON_LEDGE,  ## hanging from a ledge
	ON_PLATFORM,  ## standing on something thin
	HURT,  ## under 60% health, with something to heal with
	SUPER_READY,  ## the Ember bar is full
	NEW_GEAR,  ## found gear is waiting in the bag, and nobody is fighting
	UNREAD_LORE,  ## standing by an unread lore station in the bunker
	HAS_PARTNER,  ## more than one hero is unlocked, so party gear matters
}

## What it teaches. It goes away when the hero does this, wherever they do it.
@export_enum("move", "jump", "light", "heavy", "dodge", "crouch", "climb", "dash", "shield", "gate", "guard", "drop", "item", "gear", "super", "map", "hub_talk", "hub_lore", "hub_board", "hub_shop", "hub_map", "hub_crew", "hub_jukebox", "hub_save", "hub_rest", "hub_soak")
var teaches := "move":
	set(v):
		teaches = v
		queue_redraw()
## The words next to the buttons. Short.
@export var text := "Move":
	set(v):
		text = v
		queue_redraw()
## Buttons to show, from the input map: move_left, jump, attack_light...
@export var buttons: Array[StringName] = []
@export var when := When.ANY_TIME
## How far to the right it reaches, in pixels, and how far up and down.
@export var length := 400.0:
	set(v):
		length = v
		queue_redraw()
@export var height := 200.0
## Only while this enemy is still up. Empty: no enemy needed.
@export var enemy: NodePath
## The first time, everything slows down for a moment so there's time to react.
@export var slow_down := false


func reaches(at: Vector2) -> bool:
	return at.x >= global_position.x and at.x <= global_position.x + length and absf(at.y - global_position.y) <= height


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var c := Color(0.5, 1.0, 0.7)
	draw_line(Vector2(0, -60), Vector2(0, 6), c, 2.0)
	draw_dashed_line(Vector2.ZERO, Vector2(minf(length, 4000.0), 0), c, 1.0, 8.0)
	StageDraw.label(self, Vector2(4, -52), "lesson: %s (%s)" % [teaches, text], c)
