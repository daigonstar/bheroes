@tool
class_name KeepsakePickup
extends Area2D
## A collectable lying in the world: a name tag, an Ember Core, a Hollow's lost
## memory. Touch it to keep it. Its name and words come from the file with the
## same id in data/collectables/.

@export var collectable_id: StringName = &""
## Stays hidden until this mark has been left. Empty: always there.
@export var appears_after: StringName = &""

var _t := 0.0
var _data: CollectableData


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	z_index = 5
	if Engine.is_editor_hint():
		return
	_data = Party.get_collectable(collectable_id)
	if _data == null:
		push_warning("%s: no data/collectables file has the id '%s'." % [name, collectable_id])
	if Party.has_mark(collectable_id):
		queue_free()
		return
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(22, 28)
	shape.shape = rect
	shape.position = Vector2(0, -14)
	add_child(shape)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_t += delta
	if appears_after != &"" and not Engine.is_editor_hint() and visible != Party.has_mark(appears_after):
		visible = not visible
		set_deferred(&"monitoring", visible)
	queue_redraw()


func _on_body_entered(body: Node) -> void:
	if not body is HeroController or not Party.mark(collectable_id):
		return
	(body as HeroController).play_action(&"pick_up")
	Sfx.play(&"pickup")
	GameFeel.spark(get_parent(), global_position + Vector2(0, -16), _data.color if _data else Color.WHITE, 22)
	queue_free()


func _draw() -> void:
	var kind := _data.kind if _data else CollectableData.Kind.KEEPSAKE
	var c := _data.color if _data else Color(1.0, 0.72, 0.38)
	var y := -18.0 + roundf(sin(_t * 2.6) * 2.0)
	draw_circle(Vector2(0, y), 13.0, Color(c, 0.12 + 0.06 * sin(_t * 5.0)))
	if _data and _data.set_name == "Echo Shards":
		for i in 3:
			draw_arc(Vector2(0, y), 9.0 + fposmod(_t * 9.0 + i * 6.0, 18.0), 0.0, TAU, 20, Color(c, 0.3 * (1.0 - fposmod(_t * 9.0 + i * 6.0, 18.0) / 18.0)), 1.0)
	var icon := MenuPage.icon_art(MenuPage.collectable_icon_id(_data))
	if icon == null:
		icon = InteractIcons.get_icon(InteractIcons.keepsake_icon(_data))
	if icon:
		draw_circle(Vector2(0, y), 11.0, Color(0.03, 0.02, 0.07, 0.72))
		draw_arc(Vector2(0, y), 11.0, 0.0, TAU, 24, c.lightened(0.3), 1.0)
		draw_texture_rect(icon, Rect2(-9.0, y - 9.0, 18.0, 18.0), false)
		if Engine.is_editor_hint():
			StageDraw.label(self, Vector2(10, -20), String(collectable_id), c)
		return
	match kind:
		CollectableData.Kind.EMBER_CORE:
			for i in 3:
				var r := 8.0 - i * 2.5
				var pts := PackedVector2Array([Vector2(0, y - r * 1.2), Vector2(r, y), Vector2(0, y + r * 1.2), Vector2(-r, y)])
				draw_colored_polygon(pts, c.darkened(0.45 - i * 0.22).lightened(0.3 if i == 2 else 0.0))
		CollectableData.Kind.MEMORY:
			# A torn, glowing scrap.
			var pts := PackedVector2Array([Vector2(-6, y - 5), Vector2(1, y - 7), Vector2(7, y - 3), Vector2(4, y + 6), Vector2(-5, y + 5)])
			draw_colored_polygon(pts, Color(c, 0.85))
			draw_polyline(pts + PackedVector2Array([pts[0]]), Color(1, 1, 1, 0.8), 1.0)
		_ when _data and _data.set_name == "Echo Shards":
			# A splinter of glass with somebody's voice in it.
			for i in 3:
				draw_arc(Vector2(0, y), 9.0 + fposmod(_t * 9.0 + i * 6.0, 18.0), 0.0, TAU, 20, Color(c, 0.3 * (1.0 - fposmod(_t * 9.0 + i * 6.0, 18.0) / 18.0)), 1.0)
			var glass := PackedVector2Array([Vector2(-1, y - 12), Vector2(5, y - 3), Vector2(3, y + 9), Vector2(-3, y + 11), Vector2(-6, y + 1)])
			draw_colored_polygon(glass, c.darkened(0.3))
			draw_colored_polygon(PackedVector2Array([Vector2(-1, y - 12), Vector2(1, y + 1), Vector2(-3, y + 11), Vector2(-6, y + 1)]), c.lightened(0.25))
			draw_polyline(glass + PackedVector2Array([glass[0]]), Color(1, 1, 1, 0.85), 1.0)
		_ when _data and _data.set_name == "Capsule toys":
			# A two-part plastic capsule, clear on top, with something inside.
			draw_circle(Vector2(0, y), 9.0, Color(0.08, 0.07, 0.13))
			draw_circle(Vector2(0, y), 8.0, Color(0.86, 0.93, 1.0))
			draw_rect(Rect2(-3, y - 5, 6, 5), c.darkened(0.25))
			var bowl := PackedVector2Array()
			for i in 9:
				bowl.append(Vector2(0, y) + Vector2.from_angle(PI * i / 8.0) * 8.0)
			draw_colored_polygon(bowl, c)
			draw_rect(Rect2(-8, y - 1, 16, 2), Color(0.08, 0.07, 0.13))
			draw_rect(Rect2(-5, y - 5, 2, 3), Color.WHITE)
		_ when _data and _data.set_name == "Station stamps":
			# A rubber stamp on its wooden handle, over an ink pad.
			draw_rect(Rect2(-9, y + 5, 18, 5), Color(0.08, 0.07, 0.13))
			draw_rect(Rect2(-8, y + 6, 16, 3), c.darkened(0.35))
			draw_rect(Rect2(-6, y - 1, 12, 5), c)
			draw_rect(Rect2(-2, y - 7, 4, 6), Color(0.55, 0.36, 0.22))
			draw_circle(Vector2(0, y - 9), 4.0, Color(0.7, 0.48, 0.3))
		_ when _data and _data.set_name == "Stopped watches":
			# A wristwatch on a loose strap. Its second hand tries, and goes back.
			draw_rect(Rect2(-3, y - 12, 6, 24), Color(0.36, 0.22, 0.16))
			draw_circle(Vector2(0, y), 8.0, Color(0.08, 0.07, 0.13))
			draw_circle(Vector2(0, y), 7.0, c)
			draw_circle(Vector2(0, y), 5.0, Color(0.95, 0.95, 0.88))
			draw_line(Vector2(0, y), Vector2(-2, y - 3), Color(0.12, 0.1, 0.14), 1.0)
			draw_line(Vector2(0, y), Vector2.from_angle(-PI / 2.0 - 0.15 + 0.12 * absf(sin(_t * PI))) * 4.5 + Vector2(0, y), Color(0.85, 0.25, 0.2), 1.0)
		_ when _data and _data.set_name == "Class-trip slips":
			# A folded permission slip with a signature on it.
			draw_rect(Rect2(-8, y - 9, 16, 18), Color(0.08, 0.07, 0.13))
			draw_rect(Rect2(-7, y - 8, 14, 16), c)
			for i in 3:
				draw_rect(Rect2(-5, y - 6 + i * 3, 10 - i * 2, 1), Color(0.5, 0.44, 0.4))
			draw_polyline(PackedVector2Array([Vector2(-4, y + 5), Vector2(-1, y + 3), Vector2(1, y + 6), Vector2(5, y + 3)]), Color(0.2, 0.3, 0.7), 1.0)
		_ when _data and _data.set_name == "Meridian tickets":
			# A punched card ticket.
			draw_rect(Rect2(-10, y - 6, 20, 12), Color(0.08, 0.07, 0.13))
			draw_rect(Rect2(-9, y - 5, 18, 10), Color(0.93, 0.87, 0.72))
			draw_rect(Rect2(-9, y - 5, 18, 3), c)
			draw_rect(Rect2(-6, y, 8, 1), Color(0.4, 0.34, 0.3))
			draw_circle(Vector2(6, y + 1), 1.6, Color(0.08, 0.07, 0.13))
		_:
			# A hanging wooden tag with a name brushed down it.
			draw_line(Vector2(0, y - 12), Vector2(0, y - 8), c.darkened(0.3), 1.0)
			draw_rect(Rect2(-4, y - 8, 8, 17), Color(0.2, 0.11, 0.07))
			draw_rect(Rect2(-3, y - 7, 6, 15), c)
			for i in 3:
				draw_rect(Rect2(-1.5, y - 5 + i * 4, 3, 2), Color(0.18, 0.1, 0.08))
	if Engine.is_editor_hint():
		StageDraw.label(self, Vector2(10, -20), String(collectable_id), c)
