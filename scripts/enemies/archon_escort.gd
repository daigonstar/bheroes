class_name ArchonEscort
extends Node2D
## The Archon Escort boss fight in the rail tunnel (Cinder Ward, Chapter 1).
## Phase 1 is the mag-van (MagVan, 3D); phase 2 is the Escort Sergeant
## (EscortSergeant, 2D). Passing trigger_x closes the arena, locks the camera
## and shows the boss bar. If the hero falls, the fight resets and waits at
## the trigger again. Beating it leaves the van as the wreck in the layout
## (its collider switches on) and recovers the data drive.

signal started
signal phase_changed(phase: int)
signal beaten
## The fight went back to the start (the hero died mid-fight).
signal fight_reset

const TROOPER_SCENE := preload("res://scenes/enemies/trooper.tscn")
const SERGEANT_SCENE := preload("res://scenes/enemies/escort_sergeant.tscn")
const BOSS_BAR := preload("res://scripts/ui/boss_bar.gd")
const MAX_TROOPERS := 2

@export var arena_left := 3740.0
@export var arena_right := 5000.0
@export var trigger_x := 3900.0
@export var floor_y := 150.0
## Where the van ends up, matching the van_wreck solid in layout.json.
@export var wreck_center_x := 4590.0
## Story beat: at half the van's health Sakura cuts the turret.
@export var sakura_cuts_turret := true

var phase := 0  # 0 waiting, 1 van, 2 sergeant, 3 beaten
var van: MagVan
var sergeant: EscortSergeant
var hero: HeroController
var camera: Camera2D
var set_root: Node3D
var wreck_solid: CollisionObject2D
var bar: BossBar

var _walls: Array[StaticBody2D] = []
var _troopers: Array[Node] = []
var _old_limits := Vector2i.ZERO
var _cut_done := false
var _floor_3d: StaticBody3D


func _ready() -> void:
	add_to_group(&"boss")
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	bar = BOSS_BAR.new()
	layer.add_child(bar)
	bar.visible = false
	_set_wreck_solid(false)


## Hook up the level's pieces. Call before the hero can reach the trigger.
func setup(p_hero: HeroController, p_camera: Camera2D, p_set_root: Node3D, p_wreck: CollisionObject2D) -> void:
	hero = p_hero
	camera = p_camera
	set_root = p_set_root
	wreck_solid = p_wreck
	_set_wreck_solid(false)
	if hero:
		hero.died.connect(_on_hero_died)


func _physics_process(_delta: float) -> void:
	if phase == 0 and hero and hero.state != HeroController.State.DEAD \
			and hero.global_position.x >= trigger_x and hero.global_position.x < arena_right \
			and absf(hero.global_position.y - floor_y) < 120.0:
		start_fight()
	var alive: Array[Node] = []
	for t in _troopers:
		if is_instance_valid(t) and t.state != Enemy.State.DEAD:
			alive.append(t)
	_troopers = alive
	if phase == 1 and van and sakura_cuts_turret and not _cut_done and van.projector_hp <= van.projector_max / 2:
		_cut_done = true
		_sakura_wave()


func start_fight() -> void:
	phase = 1
	_close_arena()
	van = MagVan.new()
	van.name = "MagVan"
	van.set_root = set_root
	van.min_x = arena_left + 110.0
	van.max_x = arena_right - 110.0
	add_child(van)
	van.start(arena_right + 140.0, arena_right - 230.0, floor_y)
	van.deploy_trooper.connect(_deploy_trooper)
	van.hp_changed.connect(func(v: int, m: int) -> void: bar.set_value(v, m))
	van.projector_destroyed.connect(_on_van_destroyed)
	bar.show_boss("ARCHON ESCORT", "Mag-van, Aegis projector", van.projector_hp, van.projector_max)
	_add_floor_3d()
	started.emit()
	phase_changed.emit(1)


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


func _deploy_trooper(at: Vector2) -> void:
	if _troopers.size() >= MAX_TROOPERS or phase == 0 or phase == 3:
		return
	var t := TROOPER_SCENE.instantiate() as Trooper
	t.position = Vector2(clampf(at.x, arena_left + 20.0, arena_right - 20.0), at.y)
	t.respawn_time = -1.0
	t.rifle = _troopers.size() % 2 == 1
	t.aegis_max = 20
	t.sight_range = 600.0
	t.xp_reward = 10
	t.add_to_group(&"boss_trooper")
	get_parent().add_child(t)
	_troopers.append(t)
	GameFeel.spark(get_parent(), t.position + Vector2(0, -30), Color(0.4, 0.9, 1), 10)


## The story beat from episode 1: a pink crescent from the catwalk above.
func _sakura_wave() -> void:
	var wave := SakuraWave.new()
	wave.position = Vector2(arena_left + 40.0, floor_y - 140.0)
	wave.target = van
	get_parent().add_child(wave)
	Sfx.play(&"sakura_wave")
	bar.say("SAKURA:  Heads up, rain-coat!")


func _on_van_destroyed() -> void:
	phase = 2
	phase_changed.emit(2)
	for t in _troopers:
		if is_instance_valid(t):
			t.stagger(1.5)
	van.crash_to(wreck_center_x)
	_spawn_debris(van.global_position + Vector2(0, -70), 14)
	bar.say("")
	await get_tree().create_timer(1.6, false).timeout
	if phase != 2:
		return
	_set_wreck_solid(true)
	_spawn_debris(Vector2(wreck_center_x - 90.0, floor_y - 30.0), 10)
	sergeant = SERGEANT_SCENE.instantiate() as EscortSergeant
	sergeant.position = Vector2(wreck_center_x - 130.0, floor_y)
	sergeant.facing = -1
	get_parent().add_child(sergeant)
	sergeant.velocity = Vector2(-120, -220)
	sergeant.defeated.connect(_on_sergeant_defeated)
	sergeant.called_reinforcements.connect(func(_at: Vector2) -> void:
		_deploy_trooper(Vector2(wreck_center_x - 100.0, floor_y)))
	bar.show_boss("ESCORT SERGEANT", "Archon Escort", sergeant.max_hp, sergeant.max_hp)
	bar.track(sergeant)


func _on_sergeant_defeated(_e: Node) -> void:
	phase = 3
	bar.say("DATA DRIVE RECOVERED")
	for t in _troopers:
		if is_instance_valid(t):
			# The last trooper runs for the dark, as in the story.
			t.passive = true
			t.velocity = Vector2(-160, -120)
			t.stagger(0.4)
	await get_tree().create_timer(2.5, false).timeout
	bar.visible = false
	_open_arena()
	_remove_floor_3d_later()
	beaten.emit()


func _on_hero_died() -> void:
	if phase in [0, 3]:
		return
	await get_tree().create_timer(1.2, false).timeout
	# The sergeant can go down in the same moment as the hero: that's a win.
	if phase != 3:
		reset_fight()


## Back to the start: van and sergeant gone, arena open, trigger armed.
func reset_fight() -> void:
	phase = 0
	_cut_done = false
	if is_instance_valid(van):
		van.queue_free()
	if is_instance_valid(sergeant):
		sergeant.queue_free()
	for t in get_tree().get_nodes_in_group(&"boss_trooper"):
		t.queue_free()
	_troopers.clear()
	_set_wreck_solid(false)
	_open_arena()
	bar.visible = false
	if is_instance_valid(_floor_3d):
		_floor_3d.queue_free()
	fight_reset.emit()


## Skip the fight (tests, or a save where it's done): the wreck in place.
func mark_beaten() -> void:
	reset_fight()
	phase = 3
	van = MagVan.new()
	van.set_root = set_root
	add_child(van)
	van.park_wreck(wreck_center_x, floor_y)
	_set_wreck_solid(true)


func _set_wreck_solid(on: bool) -> void:
	if wreck_solid == null:
		return
	for child in wreck_solid.get_children():
		if child is CollisionShape2D:
			child.set_deferred(&"disabled", not on)
	wreck_solid.set_deferred(&"collision_layer", 1 if on else 0)


# --- Debris (Jolt 3D rigid bodies) ----------------------------------------

func _add_floor_3d() -> void:
	if set_root == null or is_instance_valid(_floor_3d):
		return
	_floor_3d = StaticBody3D.new()
	_floor_3d.name = "BossFloor"
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	_floor_3d.add_child(shape)
	_floor_3d.position = Vector3(0, -floor_y / MagVan.PX_PER_M, 0)
	set_root.add_child(_floor_3d)


func _remove_floor_3d_later() -> void:
	await get_tree().create_timer(8.0, false).timeout
	if is_instance_valid(_floor_3d):
		_floor_3d.queue_free()


## Armour plates and glass thrown off the van: low-poly 3D chunks on Jolt.
func _spawn_debris(at: Vector2, count: int) -> void:
	if set_root == null:
		return
	var origin := Vector3(at.x / MagVan.PX_PER_M, -at.y / MagVan.PX_PER_M, 0.4)
	var colors := [Color(0.32, 0.31, 0.36), Color(0.2, 0.2, 0.24), Color(0.55, 0.3, 0.9), Color(0.5, 0.48, 0.5)]
	for i in count:
		var body := RigidBody3D.new()
		var size := Vector3(randf_range(0.12, 0.45), randf_range(0.05, 0.15), randf_range(0.12, 0.4))
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = size
		var mat := StandardMaterial3D.new()
		mat.albedo_color = colors[i % colors.size()]
		if i % colors.size() == 2:
			mat.emission_enabled = true
			mat.emission = Color(0.6, 0.35, 1.0)
		mat.roughness = 0.9
		box.material = mat
		mesh.mesh = box
		body.add_child(mesh)
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		shape.shape = bs
		body.add_child(shape)
		body.mass = 0.4
		body.position = origin + Vector3(randf_range(-1.2, 1.2), randf_range(0.0, 0.6), randf_range(-0.3, 0.3))
		body.linear_velocity = Vector3(randf_range(-4.0, 4.0), randf_range(3.0, 7.0), randf_range(0.0, 2.5))
		body.angular_velocity = Vector3(randf_range(-10, 10), randf_range(-10, 10), randf_range(-10, 10))
		set_root.add_child(body)
		get_tree().create_timer(7.0 + randf() * 2.0, false).timeout.connect(body.queue_free)
