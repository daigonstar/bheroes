class_name StrikeLine
extends Node2D
## A thin line that shows where a beam or a cut is about to land, then lands it
## (as a RailBeam). Bosses use a few at once to fill part of the arena: read
## the lines, stand in the gap, or roll through as they flash.
##   StrikeLine.warn(parent, from, dir, 400.0, {"wait": 0.9, "damage": 14})

const FLASH := 0.14

var dir := Vector2.DOWN
var length := 320.0
var wait := 0.9
var damage := 14
var bite := 0.45
## Goes through a guard.
var unblockable := false
var color := Color(1.0, 0.35, 0.3)
var source: Node2D

var _age := 0.0


static func warn(parent: Node, from: Vector2, p_dir: Vector2, p_length: float, props: Dictionary = {}) -> StrikeLine:
	var s := StrikeLine.new()
	s.position = from
	s.dir = p_dir.normalized()
	s.length = p_length
	for key: String in props:
		s.set(key, props[key])
	s.z_index = 14
	s.add_to_group(&"strike_line")
	parent.add_child(s)
	return s


## Take away every line still waiting to land (the fight stopped or changed).
static func clear(tree: SceneTree) -> void:
	for s in tree.get_nodes_in_group(&"strike_line"):
		s.queue_free()


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= wait:
		var from_boss := source as BossBody if is_instance_valid(source) else null
		var hurts := roundi(damage * from_boss.power) if from_boss else damage
		RailBeam.fire(get_parent(), global_position, dir, length, from_boss, hurts, color, bite, unblockable)
		queue_free()
	queue_redraw()


func _draw() -> void:
	var t := clampf(_age / wait, 0.0, 1.0)
	var about_to := wait - _age < FLASH
	draw_line(Vector2.ZERO, dir * length, Color(1, 1, 1, 0.9) if about_to else Color(color, 0.25 + 0.5 * t), 3.0 if about_to else 1.0)
	draw_line(Vector2.ZERO, dir * length * t, Color(color, 0.8), 2.0)
