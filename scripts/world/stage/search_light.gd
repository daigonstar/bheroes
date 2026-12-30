@tool
class_name SearchLight
extends Node2D
## A searchlight sweeping back and forth. Place the node at the lamp. Stand in
## the beam for spot_time seconds and it turns red and calls in a Red Circuit
## blade, up to max_calls times. Keep moving, or hide under something solid.

signal spotted

const LAYER_WORLD := 1
const SLICES := 10  ## how many thin wedges the beam is drawn with

@export_file("*.tscn") var calls_in := "res://scenes/enemies/red_samurai.tscn"
@export var max_calls := 2
@export var spot_time := 0.45
## Length of the beam (px) and how wide it opens (degrees).
@export var reach := 300.0:
	set(v):
		reach = v
		queue_redraw()
@export var spread := 13.0:
	set(v):
		spread = v
		queue_redraw()
## How far it swings to each side of straight down (degrees), and one full swing in seconds.
@export var swing := 34.0
@export var swing_time := 5.0
@export var phase_offset := 0.0

var _clock := 0.0
var _seen := 0.0
var _alarm := 0.0
var _calls := 0
var _spawned: Array[Node] = []


func _ready() -> void:
	_clock = phase_offset
	z_index = 4
	if not Engine.is_editor_hint():
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = mat


func beam_angle() -> float:
	return deg_to_rad(swing) * sin(_clock * TAU / swing_time)


## Is this point (global) inside the beam, with nothing solid in between?
func sees(point: Vector2) -> bool:
	var to := point - global_position
	if to.length() > reach or absf(angle_difference(Vector2.DOWN.rotated(beam_angle()).angle(), to.angle())) > deg_to_rad(spread) / 2.0:
		return false
	var query := PhysicsRayQueryParameters2D.create(global_position, point, LAYER_WORLD)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_alarm = maxf(_alarm - delta, 0.0)
	if _alarm <= 0.0:
		_clock += delta  # it holds still while the alarm is on
	var hero := get_tree().get_first_node_in_group(&"hero") as HeroController
	if hero and hero.state != HeroController.State.DEAD and sees(hero.global_position + Vector2(0, -30)):
		_seen += delta
		if _seen >= spot_time and _alarm <= 0.0:
			_raise_alarm(hero)
	else:
		_seen = maxf(_seen - delta * 2.0, 0.0)
	queue_redraw()


func _raise_alarm(hero: HeroController) -> void:
	_alarm = 2.0
	_seen = 0.0
	spotted.emit()
	Sfx.play_at(&"turret_fire", global_position)
	_spawned = _spawned.filter(func(e: Variant) -> bool: return is_instance_valid(e))
	if _calls >= max_calls or not _spawned.is_empty():
		return
	_calls += 1
	var enemy := (load(calls_in) as PackedScene).instantiate() as Enemy
	enemy.position = hero.global_position + Vector2(130.0 * hero.facing, -150.0)
	enemy.xp_reward = 15
	hero.get_parent().add_child(enemy)
	_spawned.append(enemy)


func _draw() -> void:
	var a := deg_to_rad(swing) if Engine.is_editor_hint() else beam_angle()
	var half := deg_to_rad(spread) / 2.0
	var c := Color(1.0, 0.3, 0.25) if _alarm > 0.0 else Color(1.0, 0.9, 0.72).lerp(Color(1.0, 0.45, 0.3), clampf(_seen / spot_time, 0, 1))
	for angle: float in ([a, -a, 0.0] if Engine.is_editor_hint() else [a]):
		for i in SLICES:  # brightest down the middle, faint at the edges and gone at the end
			var from := lerpf(-half, half, float(i) / SLICES)
			var to := lerpf(-half, half, float(i + 1) / SLICES)
			var bright := 0.1 + 0.34 * (1.0 - absf(from + to) / (2.0 * half))
			var pts := PackedVector2Array([Vector2.ZERO, Vector2.DOWN.rotated(angle + to) * reach, Vector2.DOWN.rotated(angle + from) * reach])
			draw_polygon(pts, PackedColorArray([Color(c, bright), Color(c, 0.0), Color(c, 0.0)]))
	draw_circle(Vector2.ZERO, 5.0, c)
	draw_circle(Vector2.ZERO, 3.0, Color.WHITE)
	if Engine.is_editor_hint():
		StageDraw.label(self, Vector2(8, -4), "%s (searchlight)" % name, c)
