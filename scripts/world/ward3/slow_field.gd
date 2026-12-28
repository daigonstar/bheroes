class_name SlowField
extends Node2D
## A patch of thick air on the floor that makes the heroes run slowly for as long
## as they stand in it. The containment squads throw it (ContainmentUnit). Step
## or roll out of it. It does no harm by itself.
##   SlowField.drop(parent, at, 60.0, 4.0)

const RISES := 0.35

var radius := 60.0
var life := 4.0
var share := 0.5
var _age := 0.0


static func drop(parent: Node, at: Vector2, p_radius: float, p_life: float, p_share := 0.5) -> SlowField:
	var f := SlowField.new()
	f.position = at
	f.radius = p_radius
	f.life = p_life
	f.share = p_share
	f.z_index = 5
	f.add_to_group(&"slow_field")
	parent.add_child(f)
	return f


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= life:
		queue_free()
		return
	if _age > RISES:
		for h in get_tree().get_nodes_in_group(&"hero"):
			if h is HeroController and (h.global_position + Vector2(0, -20)).distance_to(global_position) < radius:
				h.slow_down(share, 0.15)
	queue_redraw()


func _draw() -> void:
	var glow := StasisPocket.EMERALD
	var r := radius * minf(_age / RISES, 1.0)
	var fade := clampf((life - _age) * 2.0, 0.0, 1.0)
	var dome := PackedVector2Array([Vector2(-r, 0)])
	for i in 17:
		dome.append(Vector2.from_angle(PI + PI * i / 16.0) * Vector2(r, r * 0.8))
	draw_colored_polygon(dome.slice(1), Color(glow, 0.16 * fade))
	draw_polyline(dome.slice(1), Color(glow, 0.8 * fade), 1.5)
	for i in 5:
		var x := (i - 2) * r * 0.36
		var y := -fmod(_age * 14.0 + i * 17.0, r * 0.6)
		draw_rect(Rect2(x, y, 2, 2), Color(0.85, 1.0, 0.94, 0.7 * fade))
