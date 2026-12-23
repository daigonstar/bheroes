@tool
class_name HubStation
extends Area2D
## Something in the hub you can use: stand in it and press Up. Pick what it
## does with Action, then fill in the matching fields. Drag it anywhere in the
## 2D view; Size is the area the hero has to stand in.

enum Action { TALK, SHOP, MISSIONS, REST, TRAVEL }

@export var action := Action.TALK
## The word shown next to the Up prompt, e.g. "Talk".
@export var prompt := "Look":
	set(v):
		prompt = v
		queue_redraw()
@export var size := Vector2(60, 60):
	set(v):
		size = v.max(Vector2(8, 8))
		_rebuild()
## How far above the floor the prompt floats.
@export var prompt_height := 88.0
## What's said (Talk), or said first (Shop, Missions). One line per page.
## "Sakura: Hello" puts Sakura's name on the box.
@export var lines: PackedStringArray = []
## The HubNpc who does the talking, if any.
@export var speaker: NodePath
## Set to a hero's id and it only works while that hero is at home (someone
## else is leading).
@export var hero_id: StringName = &""
## Where to go (Travel).
@export_file("*.tscn") var scene := ""

## True while the hero stands here and can use it.
var active := false:
	set(v):
		if active != v:
			active = v
			queue_redraw()


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2  # hero body
	monitorable = false
	z_index = 40
	_rebuild()


func usable() -> bool:
	return hero_id == &"" or (Party.unlocked.has(hero_id) and Party.lead != null and Party.lead.id != hero_id)


func _rebuild() -> void:
	if not is_inside_tree():
		return
	var shape := get_node_or_null(^"Shape") as CollisionShape2D
	if shape == null:
		shape = CollisionShape2D.new()
		shape.name = "Shape"
		shape.debug_color = Color.TRANSPARENT
		add_child(shape)
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = Vector2(0, -size.y / 2.0)
	queue_redraw()


func _draw() -> void:
	var c := Color(1, 0.78, 0.45)
	if Engine.is_editor_hint():
		draw_rect(Rect2(-size.x / 2.0, -size.y, size.x, size.y), Color(c, 0.6), false, 1.0)
		StageDraw.label(self, Vector2(-size.x / 2.0, -size.y - 4), "%s (%s)" % [name, prompt], c)
		return
	if not active:
		return
	var font := ThemeDB.get_project_theme().default_font
	var text := "UP  " + prompt
	var w := ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x) + 12.0
	var box := Rect2(roundf(-w / 2.0), -prompt_height - 8.0, w, 14)
	draw_rect(box, Color(0.04, 0.03, 0.07, 0.92))
	draw_rect(box, Color(c, 0.8), false, 1.0)
	draw_string(font, box.position + Vector2(6, 10), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 0.92, 0.75))
