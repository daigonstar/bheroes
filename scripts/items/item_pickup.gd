class_name ItemPickup
extends Area2D
## An item lying in the world. Touch it to add it to the party's inventory.
## item_id can be a piece of equipment (data/items/) or a consumable
## (data/consumables/); a consumable is added to your supplies instead.

## Gear that a beaten enemy dropped is in this group.
const DROPPED := &"dropped_item"

@export var item_id: StringName = &""

## The world and one-way platform layers, how far down to look, and how fast drops fall.
const FLOOR_MASK := 1 | (1 << 5)
const FALL_CHECK := 600.0
const FALL_GRAVITY := 900.0

var _t := 0.0
var _color := Color.WHITE


func _ready() -> void:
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
	var cons := Party.get_consumable(item_id)
	if cons:
		_color = cons.icon_color
		return
	var item := Party.get_item(item_id)
	if item == null or Party.owned.has(item_id):
		queue_free()
		return
	_color = item.icon_color


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var y := -14.0 + roundf(sin(_t * 3.0) * 2.0)
	var glow := _color
	glow.a = 0.25 + 0.15 * sin(_t * 6.0)
	draw_circle(Vector2(0, y), 9.0, glow)
	var pts := PackedVector2Array([Vector2(0, y - 6), Vector2(5, y), Vector2(0, y + 6), Vector2(-5, y)])
	draw_colored_polygon(pts, _color)
	draw_polyline(pts + PackedVector2Array([pts[0]]), _color.lightened(0.6), 1.0)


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
		if Party.add_supply(item_id) > 0:
			GameFeel.spark(get_parent(), global_position + Vector2(0, -14), _color, 14)
			Party.supply_found.emit(cons)
			queue_free()
		return
	if Party.give(item_id):
		(body as HeroController).play_action(&"pick_up")
		Sfx.play(&"pickup")
		GameFeel.spark(get_parent(), global_position + Vector2(0, -14), _color, 20)
		queue_free()
