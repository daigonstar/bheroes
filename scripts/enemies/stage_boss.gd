class_name StageBoss
extends Node2D
## What every stage's boss fight shares: the trigger line, the walls that close
## the arena, the camera lock, the boss bar, and starting over if the party
## falls. A fight extends this and fills in _begin_fight() and
## _clear_fight(). See archon_escort.gd and relay_captain_fight.gd.
##
## phase: 0 waiting at the trigger, 1 and 2 fighting, 3 beaten.

signal started
signal phase_changed(phase: int)
signal beaten
## The fight went back to the start (the hero died mid-fight).
signal fight_reset

const BOSS_BAR := preload("res://scripts/ui/boss_bar.gd")

@export var arena_left := 3740.0
@export var arena_right := 5000.0
@export var trigger_x := 3900.0
@export var floor_y := 150.0

var phase := 0
var hero: HeroController
var camera: Camera2D
var set_root: Node3D
var bar: BossBar

var _walls: Array[StaticBody2D] = []
var _old_limits := Vector2i.ZERO


func _ready() -> void:
	add_to_group(&"boss")
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	bar = BOSS_BAR.new()
	layer.add_child(bar)
	bar.visible = false


## Hook up the level's pieces. Call before the hero can reach the trigger.
func setup(p_hero: HeroController, p_camera: Camera2D, p_set_root: Node3D, _p_wreck: CollisionObject2D = null) -> void:
	hero = p_hero
	camera = p_camera
	set_root = p_set_root
	if hero:
		hero.died.connect(_on_hero_died)


func _physics_process(_delta: float) -> void:
	if phase == 0 and hero and hero.state != HeroController.State.DEAD \
			and hero.global_position.x >= trigger_x and hero.global_position.x < arena_right \
			and absf(hero.global_position.y - floor_y) < 120.0:
		start_fight()


func start_fight() -> void:
	phase = 1
	_close_arena()
	_begin_fight()
	started.emit()
	phase_changed.emit(1)


## Back to the start: everything the fight spawned gone, arena open, trigger armed.
func reset_fight() -> void:
	phase = 0
	_clear_fight()
	_open_arena()
	bar.visible = false
	fight_reset.emit()


## Skip the fight: the arena open and the boss gone. For a save where it's
## already done, and for tests. A fight that leaves something behind (Cinder
## Ward's van) adds it in its own version.
func mark_beaten() -> void:
	reset_fight()
	phase = 3


# --- For each fight to fill in --------------------------------------------

## The hero crossed the line: bring in the boss.
func _begin_fight() -> void:
	pass


## Remove everything the fight spawned.
func _clear_fight() -> void:
	pass


# --- Arena ----------------------------------------------------------------

func _close_arena() -> void:
	for x in [arena_left - 16.0, arena_right]:
		var wall := StaticBody2D.new()
		wall.collision_layer = 1
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(16, 400)
		shape.shape = rect
		shape.position = Vector2(8, -200)
		wall.add_child(shape)
		wall.position = Vector2(x, floor_y)
		add_child(wall)
		_walls.append(wall)
	if camera:
		_old_limits = Vector2i(camera.limit_left, camera.limit_right)
		camera.limit_left = int(arena_left - 16.0)
		camera.limit_right = int(arena_right + 16.0)
	GameFeel.shake(2.0, 0.3)


func _open_arena() -> void:
	for w in _walls:
		w.queue_free()
	_walls.clear()
	if camera and _old_limits != Vector2i.ZERO:
		camera.limit_left = _old_limits.x
		camera.limit_right = _old_limits.y


func _on_hero_died() -> void:
	if phase in [0, 3]:
		return
	await get_tree().create_timer(1.2, false).timeout
	# The boss can go down in the same moment as the hero: that's a win.
	if phase in [1, 2]:
		reset_fight()
