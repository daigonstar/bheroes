class_name SakuraWave
extends Node2D
## Sakura's Wave in the Archon Escort fight: a pink crescent of compressed
## air from the tunnel catwalk that cuts the mag-van's turret rifle in half,
## as in episode 1. Placeholder drawing until the effects sheet exists.

var target: MagVan
var speed := 520.0
var _age := 0.0


func _ready() -> void:
	z_index = 20
	# The crescent lights the tunnel as it flies.
	AttackFx.flash_light(self, Vector2.ZERO, Color(1, 0.6, 0.85), 1.4, 72.0, 3.0)


func _physics_process(delta: float) -> void:
	_age += delta
	if not is_instance_valid(target):
		queue_free()
		return
	var goal := target.turret_point()
	var to := goal - global_position
	if to.length() < speed * delta * 1.5 or _age > 2.0:
		target.cut_turret()
		AttackFx.impact(get_parent(), goal, Color(1, 0.7, 0.9), 24)
		queue_free()
		return
	global_position += to.normalized() * speed * delta
	rotation = to.angle()
	if int(_age * 60.0) % 2 == 0:
		GameFeel.spark(get_parent(), global_position, Color(1, 0.6, 0.85), 2)
	queue_redraw()


func _draw() -> void:
	draw_arc(Vector2.ZERO, 18.0, -1.2, 1.2, 12, Color(1, 0.55, 0.8, 0.9), 4.0)
	draw_arc(Vector2(-3, 0), 15.0, -1.0, 1.0, 10, Color(1, 0.95, 1.0, 0.9), 1.5)
