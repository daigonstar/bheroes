class_name ChoirChanter
extends Enemy
## The voice at the back of a Glass Choir group. It hardly fights. It chants,
## and every ally in reach gets a Phase-Weave Aegis. Any hit stops the chant, so
## get past the zealots and quiet this one first.
##   chant  a ring spreads out, then the allies inside it are shielded
##   shove  a push with the staff when you stand too close

const SIPHON := Color(0.74, 0.5, 1.0)

@export var chant_range := 260.0
## How much of an Aegis the chant gives.
@export var chant_aegis := 22

var _chant := EnemyMove.make(&"chant", {"windup": 1.5, "active": 0.2, "recovery": 0.6, "cooldown": 3.2})
var _shove := EnemyMove.make(&"shove", {
	"windup": 0.45, "active": 0.14, "recovery": 0.7, "cooldown": 1.2,
	"hitbox": Rect2(8, -56, 54, 40), "damage": 7, "knockback": Vector2(260, -90),
})


func move_color(_move: EnemyMove) -> Color:
	return SIPHON


## Everyone the chant would shield: on their feet, near enough, not yet shielded.
func flock() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for e in get_tree().get_nodes_in_group(&"enemy"):
		var mate := e as Enemy
		if mate and mate != self and not mate is ChoirChanter and mate.state != State.DEAD and not mate.passive \
				and mate.global_position.distance_to(global_position) < chant_range and mate.aegis_hp <= 0 \
				and not (mate is ChoirZealot and (mate as ChoirZealot).under_water()):
			out.append(mate)
	return out


func _think(delta: float) -> void:
	var target := find_target()
	var to := target.global_position - global_position if target else Vector2.INF
	if target == null or absf(to.x) > sight_range or absf(to.y) > 160.0:
		state = State.IDLE
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		return
	face(target)
	state = State.CHASE
	var dx := absf(to.x)
	if _cooldown <= 0.0 and dx < 60.0:
		start_move(_shove)
	elif _cooldown <= 0.0 and not flock().is_empty():
		start_move(_chant)
	else:
		var back := dx < 150.0
		velocity.x = move_toward(velocity.x, -facing * walk_speed if back else 0.0, 500.0 * delta)
		_play(&"walk" if back else &"idle")


func _move_started(move: EnemyMove) -> void:
	if move != _chant:
		return
	Sfx.play_at(&"overcharge", global_position, -8.0)
	for mate in flock():
		mate.aegis_max = maxi(mate.aegis_max, chant_aegis)
		mate.aegis_hp = mate.aegis_max
		mate._aegis_glow = 1.0


func _draw() -> void:
	super()
	if state == State.WINDUP and current_move == _chant:
		var t := _state_time / _chant.windup
		for k in 3:
			var r := chant_range * fmod(t * 1.4 + k / 3.0, 1.0)
			draw_arc(Vector2(0, -34), r, 0.0, TAU, 48, Color(SIPHON, 0.55 * (1.0 - r / chant_range)), 2.0)
