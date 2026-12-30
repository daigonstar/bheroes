class_name RailLancer
extends Enemy
## Red Circuit rail-lancer: holds a high spot and snipes. A thin red line
## follows you, locks for a moment (it turns bright), then the shot lands along
## it at once. Step off the line, dodge or guard. Up close it only has a shove.
##
## While it aims, the kneeling picture is drawn in two pieces so the gun turns
## with the laser: aim.png, cut from the sheet by tools/make_lancer_aim.py.

const RED := Color(1.0, 0.36, 0.32)

const AIM_ART := "res://assets/enemies/rail_lancer/aim.png"
## Where the gun turns: its butt, against the shoulder. From the feet, facing right.
const PIVOT := Vector2(-12.7, -37.0)
## From there to the end of the barrel, with the gun held level.
const BARREL := Vector2(63.0, -4.0)
## The steepest it can point, up or down.
const STEEPEST := deg_to_rad(80.0)
const CHEST := Vector2(0, -28)  ## where on a hero it aims
## How far a shot throws the barrel up.
const KICK := deg_to_rad(9.0)

@export var range_max := 460.0
@export var range_min := 60.0
@export var lock_time := 0.32
@export var shot_damage := 14

var _tilt := 0.0
var _body_art: Sprite2D
var _gun_art: Sprite2D
var _shot := EnemyMove.make(&"shoot", {"windup": 1.15, "active": 0.25, "recovery": 0.7, "cooldown": 1.7})
var _shove := EnemyMove.make(&"attack", {
	"windup": 0.35, "active": 0.12, "recovery": 0.45, "cooldown": 1.0,
	"hitbox": Rect2(4, -50, 40, 36), "damage": 6, "knockback": Vector2(260, -100),
})


func _think(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	_play(&"idle")
	var target := find_target()
	if target == null:
		return
	var to := target.global_position - global_position
	if to.length() > range_max:
		return
	face(target)
	if _cooldown > 0.0:
		return
	if absf(to.x) < range_min and absf(to.y) < 40.0:
		start_move(_shove)
	elif absf(to.y) < 220.0 and absf(_tilt_to(target.global_position + CHEST)) < STEEPEST:
		start_move(_shot)


func _ready() -> void:
	super._ready()
	var sheet := SpriteSheet.load_sheet(sprite_sheet)
	var fine := ImageTexture.create_from_image((load(AIM_ART) as Texture2D).get_image())
	fine.set_size_override(Vector2i(fine.get_size()) / sheet.density)
	_body_art = _add_piece(fine, sheet, 0)
	_gun_art = _add_piece(fine, sheet, 1)
	_gun_art.position = PIVOT
	_gun_art.offset = -sheet.anchor - PIVOT
	_show_aim(false)


## The pieces hang on the sprite, so they flash, jolt and fade along with it.
func _add_piece(art: Texture2D, sheet: SpriteSheet, cell: int) -> Sprite2D:
	var piece := Sprite2D.new()
	piece.texture = art
	piece.region_enabled = true
	piece.region_rect = Rect2(Vector2(cell * sheet.cell_size.x, 0), sheet.cell_size)
	piece.centered = false
	piece.offset = -sheet.anchor
	piece.texture_filter = sheet.filter_2d()
	piece.self_modulate = tint
	piece.use_parent_material = true
	sprite.add_child(piece)
	return piece


func _show_aim(on: bool) -> void:
	_body_art.visible = on
	_gun_art.visible = on
	sprite.self_modulate = Color(tint, 0.0) if on else tint


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var aiming := current_move == _shot and state in [State.WINDUP, State.ATTACK]
	_show_aim(aiming)
	if aiming:
		var kick := KICK * maxf(1.0 - _state_time / _shot.active, 0.0) if state == State.ATTACK else 0.0
		_gun_art.rotation = _tilt - kick


## How far to tilt the gun, down being positive, for the barrel to point at `at`.
## The barrel sits a little above the pivot, so the straight line misses by that much.
func _tilt_to(at: Vector2) -> float:
	var to := at - _pivot()
	to.x *= facing
	return to.angle() + asin(clampf(-BARREL.y / maxf(to.length(), 1.0), -1.0, 1.0))


func _pivot() -> Vector2:
	return global_position + PIVOT * Vector2(facing, 1)


func _aim_direction() -> Vector2:
	return Vector2.from_angle(_tilt) * Vector2(facing, 1)


## The end of the barrel, pulled back if a wall is in the way.
func muzzle() -> Vector2:
	var breech := _pivot() + Vector2(0, BARREL.y).rotated(_tilt) * Vector2(facing, 1)
	return RailBeam.end_point(self, breech, _aim_direction(), BARREL.x)


func is_locked() -> bool:
	return state == State.WINDUP and current_move == _shot and _state_time > _shot.windup - lock_time


func _windup_tick(move: EnemyMove, _delta: float) -> void:
	if move != _shot or is_locked():
		return
	var target := find_target()
	if target:
		face(target)
		_tilt = clampf(_tilt_to(target.global_position + CHEST), -STEEPEST, STEEPEST)


func _move_started(move: EnemyMove) -> void:
	if move == _shot:
		RailBeam.fire(get_parent(), muzzle(), _aim_direction(), range_max + 80.0, self, shot_damage)


func move_color(_move: EnemyMove) -> Color:
	return RED


func _draw() -> void:
	super._draw()
	if state == State.WINDUP and current_move == _shot:
		var from := muzzle()
		var end := RailBeam.end_point(self, from, _aim_direction(), range_max + 80.0)
		var a := 0.95 if is_locked() else 0.4
		draw_line(from - global_position, end - global_position, Color(RED, a), 2.0 if is_locked() else 1.0)
		draw_circle(from - global_position, 2.0 + 3.0 * _state_time / _shot.windup, Color(RED, 0.8))
