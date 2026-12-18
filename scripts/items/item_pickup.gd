class_name ItemPickup
extends Area2D
## An item lying in the world. Touch it to add it to the party's inventory.
## item_id can be a piece of equipment (data/items/) or a consumable
## (data/consumables/); a consumable is added to your supplies instead.

@export var item_id: StringName = &""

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
