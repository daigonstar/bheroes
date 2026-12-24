class_name ArchonEscort
extends StageBoss
## The Archon Escort boss fight in the rail tunnel (Cinder Ward, Chapter 1).
## Phase 1 is the mag-van (MagVan, 3D); phase 2 is the Escort Sergeant
## (EscortSergeant, 2D). Passing trigger_x closes the arena, locks the camera
## and plays the entrance (see StageBoss). At half the van's health Sakura joins
## in a scene of her own (scenes/story/sakura_joins.tscn) and cuts the turret.
## If the hero falls, the fight picks up at the last part it got to: the van,
## the van after Sakura, or the sergeant. The wreck slides back against the far
## wall and never gets in the way. Beating the sergeant recovers the data drive.

const TROOPER_SCENE := preload("res://scenes/enemies/trooper.tscn")
const SERGEANT_SCENE := preload("res://scenes/enemies/escort_sergeant.tscn")
const MAX_TROOPERS := 2
const JOINS := "res://scenes/story/sakura_joins.tscn"
## How far the fight has got, for starting again after a defeat.
enum Part { VAN, WITH_SAKURA, SERGEANT }

## Where the van ends up, matching the van_wreck solid in layout.json.
@export var wreck_center_x := 4590.0
## Story beat: at half the van's health Sakura cuts the turret.
@export var sakura_cuts_turret := true
## Said over the van's arrival, with stage directions (see StoryScene).
@export var meeting := PackedStringArray([
	"@sound horn", "@camera 930 0 1.0", "@wait 1.6",
	"TROOPER: Sir? Contact on the track, sir. One man.",
	"SERGEANT: One man doesn't stop an escort. Drive.",
	"@camera 330 0 0.6", "RENJI: Lantern. It's here."])

var van: MagVan
var sergeant: EscortSergeant
var wreck_solid: CollisionObject2D

var _troopers: Array[Node] = []
var reached := Part.VAN
var _cut_done := false
var _floor_3d: StaticBody3D


func _ready() -> void:
	super._ready()
	_set_wreck_solid()


func setup(p_hero: HeroController, p_camera: Camera2D, p_set_root: Node3D, p_wreck: CollisionObject2D = null) -> void:
	super.setup(p_hero, p_camera, p_set_root, p_wreck)
	wreck_solid = p_wreck
	_set_wreck_solid()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var alive: Array[Node] = []
	for t in _troopers:
		if is_instance_valid(t) and t.state != Enemy.State.DEAD:
			alive.append(t)
	_troopers = alive
	if phase == 1 and van and sakura_cuts_turret and not _cut_done and van.projector_hp <= van.projector_max / 2:
		_cut_done = true
		_sakura_joins()


func _begin_fight() -> void:
	_add_floor_3d()
	if reached == Part.SERGEANT:
		phase = 2
		_park_wreck()
		_sergeant_steps_out()
		return
	van = MagVan.new()
	van.name = "MagVan"
	van.set_root = set_root
	van.min_x = arena_left + 110.0
	van.max_x = arena_right - 110.0
	add_child(van)
	van.held = not introduced
	if reached == Part.WITH_SAKURA:
		_cut_done = true
		van.projector_hp = van.projector_max / 2
	van.start(arena_right + 140.0, arena_right - 230.0, floor_y)
	van.deploy_trooper.connect(_deploy_trooper)
	van.hp_changed.connect(func(v: int, m: int) -> void: bar.set_value(v, m))
	van.projector_destroyed.connect(_on_van_destroyed)
	if reached == Part.WITH_SAKURA:
		van.start_without_turret()


func _entrance() -> void:
	await scene.perform(meeting)


func _entrance_seconds() -> float:
	return seconds_to_play(meeting)


func _open_fight() -> void:
	freeze_enemies(false)
	if is_instance_valid(van) and phase == 1:
		van.held = false
		bar.show_boss(boss_title, boss_subtitle, van.projector_hp, van.projector_max)
		bar.notch(PackedFloat32Array([0.5]))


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
	t.frozen = scene.playing
	_troopers.append(t)
	GameFeel.spark(get_parent(), t.position + Vector2(0, -30), Color(0.4, 0.9, 1), 10)


## Half the van's health: Sakura is on the catwalk. The first time it's a scene
## of its own; once she's in the crew she just does it again.
func _sakura_joins() -> void:
	reached = Part.WITH_SAKURA
	if Party.unlocked.has(&"sakura") or not ResourceLoader.exists(JOINS):
		_sakura_wave("SAKURA: Same turret, second try!" if Party.unlocked.has(&"sakura") else "SAKURA: Heads up, rain-coat!")
		Party.join(&"sakura")
		return
	var take := _take
	clear_shots()
	var joins := (load(JOINS) as PackedScene).instantiate() as StoryScene
	joins.position = Vector2(arena_left, floor_y)
	get_parent().add_child(joins)
	joins.cue.connect(func(what: StringName) -> void:
		if what == &"cut_turret" and not joins.skipped:
			_sakura_wave("", Vector2(70, -150)))
	# Out from between the two of them, wherever its last charge left it.
	van.stand_at(arena_left + 650.0)
	await joins.play(hero)
	joins.queue_free()
	Party.join(&"sakura")
	if take == _take and is_instance_valid(van) and van.turret_alive:
		van.cut_turret()


## A pink crescent from the catwalk above.
func _sakura_wave(line: String, from := Vector2(40, -140)) -> void:
	var wave := SakuraWave.new()
	wave.position = Vector2(arena_left, floor_y) + from
	wave.target = van
	get_parent().add_child(wave)
	Sfx.play(&"sakura_wave")
	if line != "":
		StoryCaption.say(get_tree(), [line])


func _on_van_destroyed() -> void:
	phase = 2
	reached = Part.SERGEANT
	phase_changed.emit(2)
	var take := _take
	clear_shots()
	for t in _troopers:
		if is_instance_valid(t):
			t.stagger(1.5)
	van.crash_to(wreck_center_x)
	_spawn_debris(van.global_position + Vector2(0, -70), 14)
	bar.say("")
	await get_tree().create_timer(1.6, false).timeout
	if phase != 2 or take != _take:
		return
	_spawn_debris(Vector2(wreck_center_x - 90.0, floor_y - 30.0), 10)
	_sergeant_steps_out()


## He kicks his way out of the wreck, his name lands, and he comes for you.
func _sergeant_steps_out() -> void:
	var take := _take
	sergeant = SERGEANT_SCENE.instantiate() as EscortSergeant
	sergeant.position = Vector2(wreck_center_x - 130.0, floor_y)
	sergeant.facing = -1
	get_parent().add_child(sergeant)
	sergeant.velocity = Vector2(-120, -220)
	sergeant.defeated.connect(_on_sergeant_defeated)
	sergeant.called_reinforcements.connect(func(_at: Vector2) -> void:
		_deploy_trooper(Vector2(wreck_center_x - 100.0, floor_y)))
	bar.show_boss("ESCORT SERGEANT", "Archon Escort", sergeant.max_hp, sergeant.max_hp)
	bar.notch(PackedFloat32Array([0.45]))
	bar.track(sergeant)
	sergeant.frozen = true
	Sfx.play(&"van_impact")
	card.show_name("ESCORT SERGEANT", "Archon Escort")
	Sfx.play(&"boss_card")
	await get_tree().create_timer(1.0, false).timeout
	if take == _take and is_instance_valid(sergeant):
		sergeant.frozen = false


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


## Van and sergeant gone, wreck out of the way.
func _clear_fight() -> void:
	_cut_done = false
	if is_instance_valid(van):
		van.queue_free()
	if is_instance_valid(sergeant):
		sergeant.queue_free()
	for t in get_tree().get_nodes_in_group(&"boss_trooper"):
		t.queue_free()
	_troopers.clear()
	StoryCaption.hush(get_tree(), true)
	if is_instance_valid(_floor_3d):
		_floor_3d.queue_free()


## Skip the fight (tests, or a save where it's done): the wreck in place.
func mark_beaten() -> void:
	reset_fight()
	phase = 3
	_park_wreck()


func _park_wreck() -> void:
	van = MagVan.new()
	van.set_root = set_root
	add_child(van)
	van.park_wreck(wreck_center_x, floor_y)


## The layout's VanWreck block only marks the spot. It's never in the way.
func _set_wreck_solid() -> void:
	if wreck_solid == null:
		return
	for child in wreck_solid.get_children():
		if child is CollisionShape2D:
			child.set_deferred(&"disabled", true)
	wreck_solid.set_deferred(&"collision_layer", 0)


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
