class_name ChoirZealot
extends Enemy
## A Glass Choir zealot: half a face of mirrored chrome and a tuning-fork staff.
## Some wait under the black water (Submerged) and stand up when you're close.
##   thrust  a long jab with the fork. It reaches further than your sword
##   pulse   a slow siphon ring. It hurts little but takes your super meter:
##           guard it, parry it, crouch under it or jump over it

const SIPHON := Color(0.74, 0.5, 1.0)
## Height of the fork's tip in the art. The ring passes over a crouching hero.
const PULSE_Y := -46.0

## Waits under the water until a hero is within Rise Range.
@export var submerged := false
@export var rise_range := 150.0
## Super meter one pulse takes (a full meter is 100).
@export var pulse_drain := 22.0

var _rise := 1.0
var _thrust := EnemyMove.make(&"thrust", {
	"windup": 0.5, "active": 0.14, "recovery": 0.6, "cooldown": 1.0,
	"hitbox": Rect2(14, -54, 78, 16), "damage": 11, "knockback": Vector2(190, -80), "ember_drain": 10.0,
})
var _pulse := EnemyMove.make(&"pulse", {
	"windup": 0.75, "active": 0.2, "recovery": 0.7, "cooldown": 1.8,
})


func _ready() -> void:
	super()
	if submerged:
		_rise = 0.0
		visual.visible = false


func under_water() -> bool:
	return submerged


func move_color(_move: EnemyMove) -> Color:
	return SIPHON


## Stand up out of the water, now.
func surface() -> void:
	if not submerged:
		return
	submerged = false
	visual.visible = true
	_cooldown = 0.7
	Sfx.play_at(&"land_hard", global_position)
	GameFeel.spark(get_parent(), global_position + Vector2(0, -6), Color(0.6, 0.7, 0.95), 22)


func _physics_process(delta: float) -> void:
	super(delta)
	if not submerged and _rise < 1.0:
		_rise = minf(_rise + delta * 2.4, 1.0)
	visual.scale.y = maxf(_rise, 0.05)


func _think(delta: float) -> void:
	var target := find_target()
	var to := target.global_position - global_position if target else Vector2.INF
	if submerged:
		velocity.x = 0.0
		if absf(to.x) < rise_range and absf(to.y) < 110.0:
			surface()
		return
	if target == null or absf(to.x) > sight_range or absf(to.y) > 110.0:
		state = State.IDLE
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		return
	face(target)
	var dx := absf(to.x)
	state = State.CHASE
	if _cooldown > 0.0:
		var back := dx < 54.0
		velocity.x = move_toward(velocity.x, -facing * walk_speed * 0.7 if back else 0.0, 500.0 * delta)
		_play(&"walk" if back else &"idle")
	elif dx <= 82.0:
		start_move(_thrust)
	elif dx > 130.0 and dx < 280.0 and randf() < 0.025:
		start_move(_pulse)
	else:
		velocity.x = move_toward(velocity.x, facing * walk_speed, 600.0 * delta)
		_play(&"walk")


func _move_started(move: EnemyMove) -> void:
	if move == _pulse:
		Bolt.fire(get_parent(), global_position + Vector2(facing * 34, PULSE_Y), Vector2(facing * 150, 0), {
			"size": Vector2(14, 18), "damage": 6, "life": 2.4, "color": SIPHON, "ember_drain": pulse_drain,
			"knockback": Vector2(80, -40), "source": self,
		})


func take_hit(hit: HitInfo) -> bool:
	return false if submerged else super(hit)


func _draw() -> void:
	super()
	if submerged:  # rings on the water say where they are
		var t := fmod(Time.get_ticks_msec() / 1000.0 + position.x * 0.013, 1.6) / 1.6
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.22))
		for k in 2:
			var r := 8.0 + 26.0 * fmod(t + k * 0.5, 1.0)
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 24, Color(SIPHON, 0.8 * (1.0 - r / 36.0)), 2.0)
		draw_set_transform(Vector2.ZERO)
