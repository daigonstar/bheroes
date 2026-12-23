@tool
class_name PitZone
extends Area2D
## Bottomless chasm detector between rooftops or over deep shafts.
## Deals `fall_damage` and places a surviving hero back on the last safe ledge
## (`fallback_spawn`, or the level's tracked `last_safe_floor` when inside a
## stage). If the fall reduces the hero to 0 HP, normal party fall-back or
## checkpoint respawn takes over from the ledge rather than inside the pit.

signal hero_fell_in(hero: HeroController)

@export var size := Vector2(180, 120):
	set(v):
		size = v.max(Vector2(16, 16))
		_rebuild()
@export var fall_damage := 18
## Explicit ledge to return to. Leave at (0, 0) to use the stage's tracked safe
## floor position (or the left lip of the chasm if none was recorded yet).
@export var fallback_spawn := Vector2.ZERO


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	monitoring = not Engine.is_editor_hint()
	_rebuild()
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or not monitoring:
		return
	for body in get_overlapping_bodies():
		if body is HeroController:
			_handle_fall(body as HeroController)


func _rebuild() -> void:
	if not is_inside_tree():
		return
	var shape_node := get_node_or_null(^"Shape") as CollisionShape2D
	if shape_node == null:
		shape_node = CollisionShape2D.new()
		shape_node.name = "Shape"
		add_child(shape_node)
	var rect := RectangleShape2D.new()
	rect.size = size
	shape_node.shape = rect
	shape_node.position = size * 0.5
	shape_node.debug_color = Color.TRANSPARENT
	visible = Engine.is_editor_hint()
	queue_redraw()


func _on_body_entered(body: Node) -> void:
	if body is HeroController:
		_handle_fall(body as HeroController)


func _rescue_point() -> Vector2:
	if fallback_spawn != Vector2.ZERO:
		return fallback_spawn
	var stage := get_parent()
	while stage != null:
		if "last_safe_floor" in stage:
			var pt: Vector2 = stage.get("last_safe_floor")
			if pt != Vector2.ZERO:
				return pt
		stage = stage.get_parent()
	return global_position + Vector2(-28.0, -24.0)


func _hero_inside_rect(hero: HeroController) -> bool:
	var pit_rect := Rect2(global_position, size)
	var h_size := hero.hero.body_size if hero.hero else Vector2(18, 54)
	var hero_rect := Rect2(hero.global_position - Vector2(h_size.x * 0.5, h_size.y), h_size)
	return pit_rect.intersects(hero_rect)


func _handle_fall(hero: HeroController) -> void:
	# Verify live world-space overlap so Area2D's one-frame broadphase lag never
	# fires a second rescue after the hero has already been moved onto the ledge.
	if hero == null or hero.state == HeroController.State.DEAD or not _hero_inside_rect(hero):
		return
	var safe := _rescue_point()
	# Move out of the chasm immediately so neither a surviving hero nor a
	# tagging-in bench partner keeps falling below the stage.
	hero.global_position = safe
	hero.velocity = Vector2.ZERO
	# Pitfalls bypass post-hit blink frames and armour so getting knocked off a
	# roof never lets the hero fall past the rescue trigger.
	hero._invulnerable = 0.0
	var raw_damage := fall_damage + hero.stats.defense
	var hit := HitInfo.new()
	hit.damage = raw_damage
	hit.knockback = Vector2.ZERO
	hit.hitstun = 0.22
	hit.shake = 2.0
	hit.unblockable = true
	hit.source = self
	hero.take_hit(hit)
	if hero.hp > 0 and hero.state != HeroController.State.DEAD:
		hero.global_position = safe
		hero.velocity = Vector2.ZERO
		hero._invulnerable = 1.0
		GameFeel.spark(hero.get_parent(), safe + Vector2(0, -20), Color(0.75, 0.85, 1.0), 14)
	hero_fell_in.emit(hero)


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var c := Color(0.95, 0.25, 0.45)
	draw_rect(Rect2(Vector2.ZERO, size), Color(c, 0.18))
	draw_rect(Rect2(Vector2.ZERO, size), Color(c, 0.75), false, 1.5)
	StageDraw.label(self, Vector2(4, 14), "%s (pit %d dmg)" % [name, fall_damage], c)
