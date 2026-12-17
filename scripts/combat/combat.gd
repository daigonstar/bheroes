class_name Combat
extends RefCounted
## Shared hit detection. Attacks query the physics space directly on their
## active frames, so a hit can't slip between physics updates.

const LAYER_HERO_HURTBOX := 1 << 3
const LAYER_ENEMY_HURTBOX := 1 << 4

static var debug_draw := false


## Returns the hurtboxes inside rect (in global coordinates), minus excluded ones.
static func query(world: World2D, rect: Rect2, mask: int, exclude: Array = []) -> Array[Hurtbox]:
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = shape
	params.transform = Transform2D(0.0, rect.get_center())
	params.collision_mask = mask
	params.collide_with_areas = true
	params.collide_with_bodies = false
	var found: Array[Hurtbox] = []
	for result in world.direct_space_state.intersect_shape(params, 16):
		var box := result["collider"] as Hurtbox
		if box and not exclude.has(box) and not found.has(box):
			found.append(box)
	return found


## Turn an attack's local hitbox (facing right) into a global rect.
static func hitbox_rect(local: Rect2, origin: Vector2, facing: int) -> Rect2:
	var r := local
	if facing < 0:
		r.position.x = -local.position.x - local.size.x
	r.position += origin
	return r
