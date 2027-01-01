class_name ItemPickup
extends Area2D
## An item lying in the world. Touch it to add it to the party's inventory.
## item_id can be a piece of equipment (data/items/), a consumable
## (data/consumables/) or a crafting material (data/materials/).

## Gear that a beaten enemy dropped is in this group.
const DROPPED := &"dropped_item"
const ALL := &"item_pickup"

@export var item_id: StringName = &""
## How many, for consumables and materials.
@export_range(1, 99) var amount := 1
## For consumables and materials you place in a stage: a name nothing else uses,
## such as &"cache_cinder_rooftop". It can then be found once, and the save
## remembers it. Without it, it's back each time the stage loads.
@export var mark_id: StringName = &""

## The world and one-way platform layers, how far down to look, and how fast drops fall.
const FLOOR_MASK := 1 | (1 << 5)
const FALL_CHECK := 600.0
const FALL_GRAVITY := 900.0

## How close the hero has to be for the name to show, and how big the picture is.
const NEAR := 110.0
const ICON := 18.0
const FONT := preload("res://assets/fonts/BarlowCondensed-Medium.ttf")

var _t := 0.0
var _color := Color.WHITE
var _art: Texture2D
var _name := ""
var _kind := ""
var _gear := false


func _ready() -> void:
	add_to_group(ALL)
	material = CanvasItemMaterial.new()  # as bright in a dark alley as under a lamp
	(material as CanvasItemMaterial).light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16, 20)
	shape.shape = rect
	shape.position = Vector2(0, -10)
	add_child(shape)
	body_entered.connect(_on_body_entered)
	if Party.has_mark(mark_id):
		queue_free()
		return
	var cons := Party.get_consumable(item_id)
	if cons:
		_look(cons.icon_color, cons.display_name, cons.effect_line(), "", &"consumable")
		return
	var stuff := Party.get_material(item_id)
	if stuff:
		_look(stuff.icon_color, stuff.display_name, "Crafting material", "", &"material")
		return
	var item := Party.get_item(item_id)
	if item == null or Party.owned.has(item_id):
		queue_free()
		return
	_gear = true
	_look(item.icon_color, item.display_name, item.stat_line(), MenuPage.SLOT_ICONS[item.slot], &"gear")


## What it looks like and what it says when the hero comes close.
func _look(color: Color, label: String, kind: String, fallback := "", category: StringName = &"gear") -> void:
	_color = color
	_name = label
	_kind = kind
	_art = MenuPage.icon_art(item_id)
	if _art == null and fallback != "":
		_art = MenuPage.icon_art(fallback)
	if _art == null:
		_art = InteractIcons.get_icon(InteractIcons.pickup_fallback_icon(category))


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var y := -14.0 + roundf(sin(_t * 3.0) * 2.0)
	var glow := _color
	glow.a = 0.25 + 0.15 * sin(_t * 6.0)
	draw_circle(Vector2(0, y), 9.0, glow)
	if _gear:  # a beam, so gear is never mistaken for a tonic
		for i in 3:
			var half := 5.0 - i * 1.5
			draw_rect(Rect2(-half, -64, half * 2.0, 64), Color(_color, 0.07 + 0.03 * sin(_t * 3.0)))
	if _art:
		draw_circle(Vector2(0, y), ICON * 0.62, Color(0.03, 0.02, 0.07, 0.75))
		draw_arc(Vector2(0, y), ICON * 0.62, 0.0, TAU, 24, _color.lightened(0.3), 1.0)
		draw_texture_rect(_art, Rect2(-ICON * 0.5, y - ICON * 0.5, ICON, ICON), false)
		_draw_name()
		return
	var pts := PackedVector2Array([Vector2(0, y - 6), Vector2(5, y), Vector2(0, y + 6), Vector2(-5, y)])
	draw_colored_polygon(pts, _color)
	draw_polyline(pts + PackedVector2Array([pts[0]]), _color.lightened(0.6), 1.0)


func _draw_name() -> void:
	var hero := get_tree().get_first_node_in_group(&"hero") as Node2D
	if hero == null or StoryScene.showing:  # no names over a cutscene
		return
	var gap := hero.global_position.distance_to(global_position)
	if gap > NEAR:
		return
	for other: Node2D in get_tree().get_nodes_in_group(ALL):  # only the nearest, so names don't pile up
		if other != self and other.global_position.distance_to(hero.global_position) < gap:
			return
	var y := -48.0
	for line: Array in [[_name, 13, Color.WHITE], [_kind, 11, _color.lightened(0.4)]]:
		var at := Vector2(-90, y)
		draw_string_outline(FONT, at, line[0], HORIZONTAL_ALIGNMENT_CENTER, 180, line[1], 4, Color(0.03, 0.02, 0.07, 0.9))
		draw_string(FONT, at, line[0], HORIZONTAL_ALIGNMENT_CENTER, 180, line[1], line[2])
		y += 12.0


## Fall to the ground below. Used for drops, since drones die in mid-air.
func drop_to_floor() -> void:
	var from := global_position + Vector2(0, -4)
	var ray := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, FALL_CHECK), FLOOR_MASK)
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or hit["position"].y <= global_position.y + 1.0:
		return
	var floor_y: float = hit["position"].y
	var time := sqrt(2.0 * (floor_y - global_position.y) / FALL_GRAVITY)
	create_tween().tween_property(self, ^"global_position:y", floor_y, time) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _on_body_entered(body: Node) -> void:
	if not body is HeroController:
		return
	var cons := Party.get_consumable(item_id)
	if cons:
		if Party.add_supply(item_id, amount) > 0:
			Party.mark(mark_id)
			GameFeel.spark(get_parent(), global_position + Vector2(0, -14), _color, 14)
			Party.supply_found.emit(cons)
			queue_free()
		else:
			Party.supply_full.emit(cons)
		return
	if Party.add_material(item_id, amount):
		Party.mark(mark_id)
		Sfx.play(&"pickup")
		GameFeel.spark(get_parent(), global_position + Vector2(0, -14), _color, 14)
		queue_free()
		return
	if Party.give(item_id):
		(body as HeroController).play_action(&"pick_up")
		Sfx.play(&"pickup")
		GameFeel.spark(get_parent(), global_position + Vector2(0, -14), _color, 20)
		queue_free()
