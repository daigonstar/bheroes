class_name ClinicDirector
extends Enemy
## Director Shirane, who runs the Cure Clinic and believes in it. Her Aegis is
## fed by the lines over the cradles: while any of them is whole, nothing
## breaks it from the front or the back. Cut them all and she is wide open.
## Beaten, not killed.
##
## Moveset (sheets in art_source/enemies/clinic_director)
##   rounds       two measured baton cuts
##   restrain     a rush to pin you against the wall
##   sedate       three violet bolts, one after another, when you keep away
##   flatline     brings the baton down: a wave runs along the floor (jump it)
##   last_resort  at half health, once: hooks herself to the line

signal hooked_up

const VIOLET := Color(0.72, 0.42, 1.0)
const COPIED := ["id", "anim", "windup", "active", "recovery", "hitbox", "damage", "knockback", "hitstun",
	"launches", "unblockable", "lunge", "armour", "hitstop", "shake", "cooldown"]

## Where the painted cable leaves the top of each overcharge frame, from her feet.
## The rest of it, up to the ceiling, is drawn here. The last frame has let go.
const CABLE_TOP := -129.0
const CABLE_X := {&"overcharge_windup": [17.5, 6.5, -16.5, -17.5], &"overcharge": [-19.0, -19.5, -17.0]}

@export var close_range := 58.0
## How high the ceiling is over the arena, for the cable she hooks herself to.
@export var ceiling_height := 320.0

## True while at least one line feeds her Aegis. The fight sets it.
var fed := false
var on_the_line := false

var _queue: Array[EnemyMove] = []
var _last_pick: StringName = &""
var _shots_left := 0
var _shot_timer := 0.0

var _round_1 := EnemyMove.make(&"round_1", {
	"anim": &"baton_1", "windup": 0.46, "active": 0.14, "recovery": 0.14, "cooldown": 0.0,
	"hitbox": Rect2(8, -100, 72, 62), "damage": 10, "knockback": Vector2(120, -40),
})
var _round_2 := EnemyMove.make(&"round_2", {
	"anim": &"baton_3", "windup": 0.4, "active": 0.18, "recovery": 0.75, "cooldown": 1.0,
	"hitbox": Rect2(6, -110, 68, 84), "damage": 14, "knockback": Vector2(210, -230),
	"launches": true, "hitstop": 0.1, "shake": 3.0,
})
var _restrain := EnemyMove.make(&"restrain", {
	"anim": &"shield_bash", "windup": 0.62, "active": 0.42, "recovery": 0.7, "cooldown": 1.2, "armour": true,
	"hitbox": Rect2(4, -104, 46, 100), "damage": 13, "knockback": Vector2(300, -110),
	"lunge": 340.0, "shake": 3.0,
})
var _flatline := EnemyMove.make(&"flatline", {
	"anim": &"shock_slam", "windup": 0.85, "active": 0.15, "recovery": 0.95, "cooldown": 1.3, "armour": true,
	"hitbox": Rect2(10, -60, 70, 60), "damage": 16, "knockback": Vector2(170, -240),
	"launches": true, "hitstop": 0.12, "shake": 5.0,
})
var _sedate := EnemyMove.make(&"sedate", {
	"anim": &"sidearm", "windup": 0.6, "active": 0.8, "recovery": 0.5, "cooldown": 1.5,
})
var _last_resort := EnemyMove.make(&"last_resort", {
	"anim": &"overcharge", "windup": 1.1, "active": 0.3, "recovery": 0.4, "cooldown": 0.5, "armour": true,
})


func _think(delta: float) -> void:
	if not _queue.is_empty():
		start_move(_queue.pop_front())
		return
	var target := find_target()
	if target == null:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		return
	face(target)
	if not on_the_line and hp <= max_hp * 0.5:
		start_move(_last_resort)
		return
	var dx := absf(target.global_position.x - global_position.x)
	if _cooldown > 0.0:
		state = State.CHASE
		var close := dx <= close_range
		velocity.x = move_toward(velocity.x, 0.0 if close else walk_speed * facing, 600.0 * delta)
		_play(&"guard" if close else &"walk")
		return
	var pick := _sedate
	if dx <= close_range + 10.0:
		pick = _flatline if _last_pick == &"round_1" else _round_1
	elif dx <= 210.0:
		pick = _restrain if _last_pick != &"restrain" else _flatline
	elif _last_pick == &"sedate":
		pick = _flatline
	_last_pick = pick.id
	if pick == _round_1:
		_queue = [_round_2]
	start_move(pick)


func start_move(move: EnemyMove) -> void:
	super(move)
	if on_the_line and move != _last_resort:
		var fast := EnemyMove.new()
		for p: String in COPIED:
			fast.set(p, move.get(p))
		fast.windup *= 0.82
		fast.cooldown *= 0.7
		fast.damage += 2
		current_move = fast


func _windup_tick(move: EnemyMove, _delta: float) -> void:
	if move.id == &"last_resort":
		_flash_color = VIOLET
		GameFeel.shake(1.0, 0.05)


func _move_started(move: EnemyMove) -> void:
	match move.id:
		&"flatline":
			for dir in ([-1, 1] if on_the_line else [facing]):
				Bolt.fire(get_parent(), global_position + Vector2(dir * 40, 0), Vector2(dir * 240, 0), {
					"ground": true, "size": Vector2(24, 30), "damage": 11, "life": 1.7, "color": VIOLET,
					"knockback": Vector2(160, -220), "launches": true, "source": self, "sfx": &"shock_slam",
				})
		&"sedate":
			_shots_left = 4 if on_the_line else 3
			_shot_timer = 0.0
		&"last_resort":
			on_the_line = true
			Sfx.play(&"overcharge")
			GameFeel.shake(4.0, 0.4)
			AttackFx.impact(get_parent(), global_position + Vector2(0, -70), VIOLET, 40)
			hooked_up.emit()


func _active_tick(move: EnemyMove, delta: float) -> void:
	if move.id == &"sedate" and _shots_left > 0:
		_shot_timer -= delta
		if _shot_timer <= 0.0:
			_shot_timer = 0.2
			_shots_left -= 1
			var muzzle := global_position + Vector2(facing * 42, -82)
			var target := find_target()
			var aim := Vector2(facing, 0)
			if target:
				aim = (target.global_position + Vector2(0, -30) - muzzle).normalized()
				if signf(aim.x) != facing:
					aim = Vector2(facing, 0)
			Bolt.fire(get_parent(), muzzle, aim * 220.0, {"damage": 7, "source": self, "color": VIOLET})
	elif move.lunge != 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 480.0 * delta)


## The fight calls this as the lines are cut and hooked up.
func set_fed(on: bool) -> void:
	fed = on
	aegis_front_only = not on
	if on:
		aegis_hp = aegis_max
	elif aegis_up():
		break_aegis()


func take_hit(hit: HitInfo) -> bool:
	if fed and aegis_up():
		var heavy_hit := hit.breaks_aegis
		hit.breaks_aegis = false
		aegis_hp += hit.damage  # it fills as fast as it is worn down
		var result := super(hit)
		hit.breaks_aegis = heavy_hit
		return result
	return super(hit)


func stagger(time: float) -> void:
	_queue.clear()
	super(time)


func _draw() -> void:
	super()
	var xs: Array = CABLE_X.get(sprite.animation, [])
	if sprite.frame < xs.size():
		var x: float = xs[sprite.frame] * facing
		draw_line(Vector2(x, CABLE_TOP), Vector2(x, -ceiling_height), Color(0.46, 0.31, 0.6), 2.0)


func move_color(_move: EnemyMove) -> Color:
	return VIOLET


func _die(hit: HitInfo) -> void:
	super(hit)
	_queue.clear()


## Beaten, not killed: she stays where she falls.
func _dead_tick(_delta: float) -> void:
	sprite.modulate.a = 1.0
