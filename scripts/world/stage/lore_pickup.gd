@tool
class_name LorePickup
extends Area2D

## An interactive ward lore marker (data pad, posted notice, dojo plaque, or
## voicelog terminal). When the hero overlaps it, pressing Up reads the entry,
## unlocks it in Party.lore_found, and emits `examined`.

signal examined(entry: LoreData)

@export var lore_id: StringName = &""
@export var prompt := "READ"
@export var size := Vector2(28, 36):
	set(v):
		size = v.max(Vector2(16, 16))
		_rebuild()

var _hero_inside := false
var _hero: HeroController
var _t := 0.0
var _shape: CollisionShape2D


func _ready() -> void:
	add_to_group(&"cinder_lore")
	z_index = 30  # the prompt sits over people and their speech
	collision_layer = 0
	collision_mask = 2  # hero body layer
	monitoring = true
	monitorable = false
	_rebuild()
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)


func _rebuild() -> void:
	if not is_inside_tree():
		return
	_shape = get_node_or_null(^"Shape") as CollisionShape2D
	if _shape == null:
		_shape = CollisionShape2D.new()
		_shape.name = "Shape"
		add_child(_shape)
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	_shape.position = Vector2(0, -size.y * 0.5)
	_shape.debug_color = Color(0.35, 0.92, 1.0, 0.25)
	queue_redraw()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	if _hero_inside and _hero and _hero.state == HeroController.State.MOVE and Input.is_action_just_pressed(&"move_up"):
		interact()
	queue_redraw()


## Reads this lore entry and records it in Party. Safe to call from tests.
func interact() -> LoreData:
	var entry := Party.get_lore(lore_id)
	if entry == null:
		return null
	Party.discover_lore(lore_id)
	if _hero_inside and is_instance_valid(_hero):
		_hero.play_action(&"interact")
	Sfx.play_at(&"ui_accept", global_position)
	examined.emit(entry)
	queue_redraw()
	return entry


func _on_body_entered(body: Node) -> void:
	if body.is_in_group(&"hero"):
		_hero = body as HeroController
		_hero_inside = true
		queue_redraw()


func _on_body_exited(body: Node) -> void:
	if body.is_in_group(&"hero"):
		_hero_inside = false
		_hero = null
		queue_redraw()


func _draw() -> void:
	var discovered := (not Engine.is_editor_hint()) and Party.lore_found.has(lore_id)
	var pulse := 0.72 + 0.28 * sin(_t * 4.0)
	var col := Color(0.6, 0.75, 0.8, 0.65) if discovered else Color(0.35, 0.92, 1.0, pulse)
	if not Engine.is_editor_hint():
		var entry := Party.get_lore(lore_id)
		if entry and not discovered:
			col = Color(entry.accent.r, entry.accent.g, entry.accent.b, pulse)
	var bob := sin(_t * 3.0) * 2.0
	if not discovered:
		draw_circle(Vector2(0, -11 + bob), 11.0, Color(col.r, col.g, col.b, 0.16))
	var pad_icon := MenuPage.icon_art("lore_terminal_read" if discovered else "lore_terminal")
	if pad_icon == null:
		pad_icon = InteractIcons.get_icon(&"pickup_lore")
	if pad_icon:
		var tint := Color(0.85, 0.9, 0.94, 0.85) if discovered else Color(1, 1, 1, 0.9 + 0.1 * sin(_t * 4.0))
		draw_texture_rect(pad_icon, Rect2(-9.0, -20.0 + bob, 18.0, 18.0), false, tint)
	else:
		# Fallback pedestal / wall terminal silhouette.
		draw_rect(Rect2(-6, -18 + bob, 12, 14), Color(0.1, 0.14, 0.2, 0.92))
		draw_rect(Rect2(-5, -17 + bob, 10, 12), col, false, 1.0)
		draw_rect(Rect2(-3, -14 + bob, 6, 2), col)
		draw_rect(Rect2(-3, -10 + bob, 4, 2), col)
	if _hero_inside or Engine.is_editor_hint():
		var font := ThemeDB.fallback_font
		var label := prompt + ("*" if discovered else "")
		var icon := InteractIcons.get_icon(&"lore")
		var icon_w := 14.0 if icon else 0.0
		var text_width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var box_w: float = icon_w + 20.0 + text_width + 12.0
		var left: float = -box_w * 0.5
		var top := -size.y - 20.0
		draw_rect(Rect2(left, top, box_w, 17.0), Color(0.04, 0.04, 0.08, 0.9))
		draw_rect(Rect2(left, top, box_w, 17.0), Color(col.r, col.g, col.b, 0.72), false, 1.0)
		var x := left + 2.0
		if icon:
			draw_texture_rect(icon, Rect2(x + 1.0, top + 2.5, 12.0, 12.0), false)
			x += icon_w
		var key_rect := Rect2(x, top + 2.0, 16.0, 12.0)
		draw_rect(key_rect, Color(0.9, 0.85, 0.82))
		draw_rect(key_rect, Color(0.22, 0.2, 0.3), false, 1.0)
		# An up arrow: the action is Up (W, the up arrow, the stick or the d-pad).
		var tip := key_rect.position + Vector2(8, 2)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(4, 5), tip + Vector2(-4, 5)]), Color(0.04, 0.03, 0.07))
		draw_rect(Rect2(tip + Vector2(-1, 5), Vector2(2, 3)), Color(0.04, 0.03, 0.07))
		var pos := Vector2(x + 20.0, top + 12.0)
		draw_string(font, pos + Vector2(1, 1), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0, 0, 0, 0.85))
		draw_string(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col)
