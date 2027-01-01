class_name ShepherdHook
extends Node2D
## One hook on the Shepherd's rail, and the person hanging from it. Any attack
## cuts it. The person is let down where they stood. ShepherdFight makes these.

signal cut(hook: ShepherdHook)

const LAMP := Color(0.62, 0.86, 1.0)
## The hook hangs this far under the rail, and the person's feet this far under the hook.
const DROP := 26.0
const HANG := 74.0
## The same for a child, who has a picture of hanging by the collar (`hang`) and is shorter.
const CHILD_HANG := 52.0

var person: Hollow
## Where on the rail it runs: the fight moves this every frame.
var rail_point := Vector2.ZERO

var _hang := HANG
var _home := Vector2.ZERO
var _z := 0
var _t := 0.0
var _swing := 0.0
var _speed := 0.0
var _lift := 0.0
var _gone := false


## Take somebody. They come up off the ground over half a second.
static func take(who: Hollow, rail_at: Vector2, parent: Node) -> ShepherdHook:
	var hook := ShepherdHook.new()
	hook.person = who
	hook._home = who.global_position
	hook._z = who.z_index
	hook.rail_point = rail_at
	if who.sprite.sprite_frames.has_animation(&"hang"):
		who.sprite.play(&"hang")
		hook._hang = CHILD_HANG
	hook.position = who.global_position - Vector2(0, hook._hang)
	hook.z_index = 7
	parent.add_child(hook)
	return hook


func _ready() -> void:
	var box := Hurtbox.new()
	box.collision_layer = Combat.LAYER_ENEMY_HURTBOX
	box.collision_mask = 0
	box.monitoring = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(40, 46)
	shape.shape = rect
	shape.position = Vector2(0, 4)
	box.add_child(shape)
	add_child(box)
	person.z_index = 6


func take_hit(hit: HitInfo) -> bool:
	if _gone or _lift < 1.0:
		return false
	Sfx.play_at(&"turret_cut", global_position)
	AttackFx.impact(get_parent(), global_position, LAMP, 26.0, hit.facing)
	GameFeel.shake(2.0, 0.2)
	cut.emit(self)
	let_down()
	return true


func holding() -> bool:
	return not _gone


## Back to the place they've kept for three years.
func let_down(at_once := false) -> void:
	if _gone:
		return
	_gone = true
	if is_instance_valid(person):
		person.rotation = 0.0
		if person.sprite.animation == &"hang":
			person.sprite.play(person.anim)
		person.z_index = _z
		if at_once:
			person.global_position = _home
		else:
			var t := person.create_tween()
			t.tween_property(person, ^"global_position", _home, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	queue_free()


func _physics_process(delta: float) -> void:
	if _gone or not is_instance_valid(person):
		return
	_t += delta
	_lift = minf(_lift + delta * 2.0, 1.0)
	var goal := rail_point + Vector2(0, DROP)
	var before := position.x
	position = position.lerp(goal, clampf(delta * (3.0 + 7.0 * _lift), 0.0, 1.0))
	# People on a line lag behind it, and go on swinging after it stops.
	_speed += (-(position.x - before) * 0.5 - _swing * 9.0 - _speed * 1.6) * delta
	_swing = clampf(_swing + _speed * delta * 4.0, -0.5, 0.5)
	person.global_position = global_position + Vector2(0, _hang).rotated(_swing)
	person.rotation = _swing
	queue_redraw()


func _draw() -> void:
	var up := rail_point - position
	var pulse := 0.6 + 0.4 * sin(_t * 6.0)
	draw_line(up, Vector2(0, -8), Color(0.08, 0.09, 0.14), 4.0)
	draw_line(up, Vector2(0, -8), Color(0.45, 0.52, 0.62), 1.5)
	draw_rect(Rect2(-7, -9, 14, 11), Color(0.1, 0.11, 0.17))
	draw_rect(Rect2(-5, -7, 10, 7), Color(LAMP, 0.5 + 0.5 * pulse))
	draw_arc(Vector2(0, 8), 7.0, -0.4, PI + 0.4, 12, Color(0.72, 0.78, 0.86), 2.5)
	draw_arc(Vector2(0, 0), 20.0 + pulse * 2.0, 0.0, TAU, 24, Color(1, 1, 1, 0.3 * pulse), 1.0)
