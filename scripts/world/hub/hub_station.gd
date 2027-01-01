@tool
class_name HubStation
extends Area2D
## Something in the hub you can use: stand in it and press Up. Pick what it
## does with Action, then fill in the matching fields. Drag it anywhere in the
## 2D view; Size is the area the hero has to stand in.

enum Action { TALK, SHOP, MAP, REST, TRAVEL, SAVE, JUKEBOX, SOAK, BOARD, COURIER, BENCH, SIT }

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
## What's said as the story goes on, in a file of its own (data/hub/). Until
## its first point is reached, Lines above is used. A small amber light shows
## while there's something new to hear.
@export var talks: HubTalks
## Only here from this point in the story on: a mission's id, a mark or a quest.
@export var appears_after: StringName = &""
## The HubNpc who does the talking, if any.
@export var speaker: NodePath
## Moves along with the speaker, for someone who strolls about.
@export var follows := false
## What Renji does as he uses it: a row of his bunker sheet. Empty: reaches out
## for things with buttons, and turns to look at things on the wall.
@export var hero_anim: StringName = &""
@export_group("Seat")
## Where Renji sits (Sit): metres back and metres up, and which way he faces.
@export var seat_depth := 0.45
@export var seat_lift := 0.0
@export var seat_faces_left := false
## What Renji does in turn there: rows of his bunker sheet. Empty: just sits.
@export var seat_routine: PackedStringArray = []
@export_group("")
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
			global_position = who.global_position
	if not Engine.is_editor_hint() and (unread() or news() or has_alert()):
		_t += delta
		queue_redraw()


func has_alert() -> bool:
	if action == Action.COURIER:
		return not Party.ready_to_turn_in().is_empty()
	if action == Action.BOARD:
		return Party.board_quests().any(func(q: QuestData) -> bool:
			return not Party.quests_active.has(q.id) and not Party.quests_done.has(q.id))
	return false


func unread() -> bool:
	return lore_id != &"" and not Party.lore_found.has(lore_id)


## Something to say that hasn't been heard yet, or null.
func news() -> HubTalk:
	return talks.news(name) if talks and usable() else null


## What's said right now. Hearing the news makes it old.
func words() -> PackedStringArray:
	if talks == null:
		return lines
	var fresh := news()
	if fresh == null and usable():
		fresh = talks.personal_news(name)
	if fresh:
		talks.hear(name, fresh)
		queue_redraw()
		return StoryCaption.so_far(fresh.first)
	var usual := talks.usual()
	return lines if usual.is_empty() else usual


## Puts the speaker where the story has them by now.
func catch_up() -> void:
	if talks == null:
		return
	var who := get_node_or_null(speaker) as HubNpc
	for t in talks.reached():
		if t.keep_news:
			continue
		if t.move_to > 0.0 or t.change_floor:
			var nx := t.move_to if t.move_to > 0.0 else position.x
			var ny := t.move_to_y if t.change_floor else position.y
			position = Vector2(nx, ny)
			if who:
				who.place(nx, ny)
		if who:
			if not t.routine.is_empty():
				who.routine = t.routine
			who.quiet = t.quiet


## True when using it now would hand over the gift.
func gift_ready() -> bool:
	return gift_item != &"" and not Party.owned.has(gift_item) and (needs_item == &"" or Party.owned.has(needs_item))


func usable() -> bool:
	if not Party.happened(appears_after) or action == Action.SIT and not free_for(null):
		return false
	var who := get_node_or_null(speaker) as HubNpc
	return who == null or who.here()


## Whether nobody else is sitting here (Sit).
func free_for(who: HubNpc) -> bool:
	var hub := owner as SafehouseHub
	if hub == null:
		return true
	if hub.seat == self:
		return false
	return hub.get_node(^"People").get_children().all(func(npc: HubNpc) -> bool: return npc == who or not npc.sits_on(self))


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
	if (news() or has_alert()) and not active:
		var y := -prompt_height + 6.0 + roundf(sin(_t * 3.0))
		draw_colored_polygon(PackedVector2Array([Vector2(-3, y), Vector2(0, y - 3), Vector2(3, y), Vector2(0, y + 3)]), Color(c, 0.95))
	if not active:
		return
	var font := ThemeDB.get_project_theme().default_font
	var icon := InteractIcons.get_icon(InteractIcons.station_icon(self))
	var icon_w := 14.0 if icon else 0.0
	var text := Party.with_names(prompt)
	var text_w := ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x)
	var w := icon_w + 18.0 + text_w + 14.0
	var box := Rect2(roundf(-w / 2.0), -prompt_height - 10.0, w, 17.0)
	draw_rect(box, Color(0.04, 0.03, 0.07, 0.92))
	draw_rect(box, Color(c, 0.8), false, 1.0)
	var x := box.position.x + 4.0
	if icon:
		draw_texture_rect(icon, Rect2(x, box.position.y + 2.0, 12.0, 12.0), false)
		x += icon_w
	var key_rect := Rect2(x, box.position.y + 2.5, 14.0, 12.0)
	draw_rect(key_rect, Color(0.9, 0.85, 0.82))
	var tip := key_rect.position + Vector2(7.0, 2.0)
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(3.5, 4.5), tip + Vector2(-3.5, 4.5)]), Color(0.04, 0.03, 0.07))
	draw_rect(Rect2(tip + Vector2(-1.0, 4.5), Vector2(2.0, 3.0)), Color(0.04, 0.03, 0.07))
	draw_string(font, Vector2(x + 18.0, box.position.y + 12.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 0.92, 0.75))
