@tool
class_name HubStation
extends Area2D
## Something in the hub you can use: stand in it and press Up. Pick what it
## does with Action, then fill in the matching fields. Drag it anywhere in the
## 2D view; Size is the area the hero has to stand in.

enum Action { TALK, SHOP, MAP, REST, TRAVEL, SAVE }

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
## What's said (Talk), or said first (Shop, Map). One line per page.
## "Sakura: Hello" puts Sakura's name on the box.
@export var lines: PackedStringArray = []
## The HubNpc who does the talking, if any.
@export var speaker: NodePath
## Moves along with the speaker, for someone who strolls about.
@export var follows := false
## Set to a hero's id and it only works while that hero is at home (someone
## else is leading).
@export var hero_id: StringName = &""
## Where to go (Travel).
@export_file("*.tscn") var scene := ""

@export_group("Lore")
## The id of an entry in data/lore/. It's read out after Lines, and kept in the
## pause menu. A small light blinks here until it has been read.
@export var lore_id: StringName = &""
## Where the light is, from the station's own spot.
@export var glint := Vector2(0, -52):
	set(v):
		glint = v
		queue_redraw()

@export_group("Gift")
## Something it hands over, once: an item id from data/items/.
@export var gift_item: StringName = &""
## The crew must own this item first. It isn't used up.
@export var needs_item: StringName = &""
## Said when the gift is given.
@export var gift_lines: PackedStringArray = []
## Said ever after.
@export var done_lines: PackedStringArray = []

## True while the hero stands here and can use it.
var active := false:
	set(v):
		if active != v:
			active = v
			queue_redraw()


var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2  # hero body
	monitorable = false
	z_index = 40
	_rebuild()


func _process(delta: float) -> void:
	if follows and not Engine.is_editor_hint():
		var who := get_node_or_null(speaker) as Node2D
		if who:
			global_position.x = who.global_position.x
	if lore_id != &"" and not Engine.is_editor_hint() and unread():
		_t += delta
		queue_redraw()


func unread() -> bool:
	return lore_id != &"" and not Party.lore_found.has(lore_id)


## True when using it now would hand over the gift.
func gift_ready() -> bool:
	return gift_item != &"" and not Party.owned.has(gift_item) and (needs_item == &"" or Party.owned.has(needs_item))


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
		if lore_id != &"":
			draw_circle(glint, 2.0, Color(0.6, 0.95, 1.0))
		StageDraw.label(self, Vector2(-size.x / 2.0, -size.y - 4), "%s (%s)" % [name, prompt], c)
		return
	if unread() and not active:
		var s := 2.0 + roundf(1.5 + 1.5 * sin(_t * 4.0))
		draw_line(glint - Vector2(s, 0), glint + Vector2(s + 1, 0), Color(0.6, 0.95, 1.0, 0.9), 1.0)
		draw_line(glint - Vector2(0, s), glint + Vector2(0, s + 1), Color(0.6, 0.95, 1.0, 0.9), 1.0)
	if not active:
		return
	var font := ThemeDB.get_project_theme().default_font
	var text := "UP  " + prompt
	var w := ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x) + 12.0
	var box := Rect2(roundf(-w / 2.0), -prompt_height - 8.0, w, 14)
	draw_rect(box, Color(0.04, 0.03, 0.07, 0.92))
	draw_rect(box, Color(c, 0.8), false, 1.0)
	draw_string(font, box.position + Vector2(6, 10), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 0.92, 0.75))
