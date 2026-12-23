class_name RelayCaptainFight
extends StageBoss
## The fight for the Ward-7 relay (Chapter 2, "Blossoms in the Ash").
## Phase 1: the captain alone. Phase 2, at half health: he overclocks, two
## samurai come over the edge and the rail-lance on the mast starts taking
## shots. Kuro drops one samurai; Volt burns out the lance, which staggers the
## captain and opens him up. If the party falls it all starts over.

const CAPTAIN_SCENE := preload("res://scenes/enemies/relay_captain.tscn")
const SAMURAI_SCENE := preload("res://scenes/enemies/red_samurai.tscn")
const LANCE_MODEL := "res://assets/3d/ward7/kit/rail_lance.glb"
const KURO := "res://assets/heroes/kuro/anims.json"
const VOLT := "res://assets/heroes/volt/anims.json"
const CYAN := Color(0.35, 0.95, 1.0)
const RED := Color(1.0, 0.35, 0.3)
const KURO_RIM := Color(0.78, 0.66, 1.0)
const PX_PER_M := 40.0
const AIM_TIME := 1.3
const LOCK_TIME := 0.35

## Shots the rail-lance gets before Volt ends it.
@export var lance_shots := 3
@export var lance_interval := 2.6
@export_dir var texture_dir := "res://assets/textures/ward7"

var captain: RelayCaptain
var kuro: CrewCameo
var volt: CrewCameo
var lance_alive := false
var shots_fired := 0

var _blades: Array[RedSamurai] = []
var _lance_clock := 0.0
var _aim := Vector2.LEFT
var _lance_model: Node3D
## Goes up when the fight restarts, so a scene still waiting on a timer stops.
var _take := 0


func setup(p_hero: HeroController, p_camera: Camera2D, p_set_root: Node3D, p_wreck: CollisionObject2D = null) -> void:
	super.setup(p_hero, p_camera, p_set_root, p_wreck)
	if set_root and ResourceLoader.exists(LANCE_MODEL):
		var dressed := Ps1Set.new()
		dressed.own_textures = texture_dir
		dressed.add_child((load(LANCE_MODEL) as PackedScene).instantiate())
		set_root.add_child(dressed)
		var at := lance_point()
		dressed.position = Vector3(at.x / PX_PER_M, -at.y / PX_PER_M, 0.0)
		_lance_model = dressed


## The rail-lance's muzzle, high on the right.
func lance_point() -> Vector2:
	return Vector2(arena_right - 30.0, floor_y - 150.0)


func _begin_fight() -> void:
	_take += 1
	captain = CAPTAIN_SCENE.instantiate() as RelayCaptain
	captain.position = Vector2(arena_right - 200.0, floor_y)
	captain.facing = -1
	get_parent().add_child(captain)
	captain.overclocked.connect(_on_overclocked)
	captain.defeated.connect(_on_captain_defeated)
	bar.show_boss("RELAY CAPTAIN", "Red Circuit", captain.max_hp, captain.max_hp)
	bar.track(captain)
	StoryCaption.say(get_tree(), ["CAPTAIN: Scavengers. Off my roof."])


func _on_overclocked() -> void:
	phase = 2
	var take := _take
	for side in [-1, 1]:
		var s := SAMURAI_SCENE.instantiate() as RedSamurai
		s.position = Vector2(clampf(captain.global_position.x + side * 190.0, arena_left + 60.0, arena_right - 60.0), floor_y - 170.0)
		s.sight_range = 900.0
		s.xp_reward = 15
		s.credit_reward = 0
		get_parent().add_child(s)
		_blades.append(s)
	phase_changed.emit(2)
	lance_alive = true
	shots_fired = 0
	_lance_clock = 0.0
	await get_tree().create_timer(2.2, false).timeout
	if take == _take and phase == 2:
		_kuro_arrives()


## Kuro takes one of the samurai from behind.
func _kuro_arrives() -> void:
	var take := _take
	var mark: RedSamurai = null
	for s in _blades:
		if is_instance_valid(s) and s.state != Enemy.State.DEAD:
			mark = s
	var x := mark.global_position.x if mark else (arena_left + arena_right) / 2.0
	x = clampf(x - 34.0, arena_left + 40.0, arena_right - 40.0)
	kuro = CrewCameo.drop_in(get_parent(), KURO, Vector2(x, floor_y), 1, KURO_RIM)
	StoryCaption.say(get_tree(), ["KURO: You're loud. Move, or get cut."])
	while is_instance_valid(kuro) and not kuro.has_landed():
		await get_tree().physics_frame
	if take != _take or not is_instance_valid(kuro):
		return
	kuro.play(&"heavy")
	Sfx.play_at(&"swing_heavy", kuro.global_position)
	AttackFx.impact(get_parent(), kuro.global_position + Vector2(30, -34), Color(0.7, 0.55, 1.0), 26, 1)
	if is_instance_valid(mark) and mark.state != Enemy.State.DEAD:
		var hit := HitInfo.new()
		hit.damage = 999
		hit.facing = 1
		hit.knockback = Vector2(220, -200)
		hit.breaks_aegis = true
		hit.source = kuro
		mark.take_hit(hit)
	await get_tree().create_timer(0.7, false).timeout
	if take == _take and is_instance_valid(kuro):
		kuro.play(&"idle")


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if phase == 2 and lance_alive:
		_run_lance(delta)
	queue_redraw()


func _run_lance(delta: float) -> void:
	_lance_clock += delta
	var t := _lance_clock - lance_interval
	if t < 0.0:
		return
	if t < AIM_TIME - LOCK_TIME and hero:
		_aim = (hero.global_position + Vector2(0, -28) - lance_point()).normalized()
	if t >= AIM_TIME:
		_lance_clock = 0.0
		shots_fired += 1
		RailBeam.fire(get_parent(), lance_point(), _aim, 1200.0, null, 16)
		if shots_fired >= lance_shots:
			_volt_arrives()


## Volt's Plasma Beam takes the rail-lance off the mast.
func _volt_arrives() -> void:
	lance_alive = false
	var take := _take
	volt = CrewCameo.drop_in(get_parent(), VOLT, Vector2(arena_left + 70.0, floor_y), 1, CYAN)
	StoryCaption.say(get_tree(), ["VOLT: Survival probability without intervention: 27.4 percent."])
	while is_instance_valid(volt) and not volt.has_landed():
		await get_tree().physics_frame
	if take != _take or not is_instance_valid(volt):
		return
	volt.play(&"special")
	await get_tree().create_timer(0.35, false).timeout
	if take != _take or not is_instance_valid(volt):
		return
	var from := volt.global_position + Vector2(26, -40)
	RailBeam.fire(get_parent(), from, (lance_point() - from).normalized(), from.distance_to(lance_point()), null, 0, CYAN)
	AttackFx.impact(get_parent(), lance_point(), CYAN, 60)
	Sfx.play(&"van_destroyed")
	GameFeel.shake(5.0, 0.4)
	if _lance_model:
		_lance_model.visible = false
	if is_instance_valid(captain) and captain.state != Enemy.State.DEAD:
		captain.stagger(3.0)
	StoryCaption.say(get_tree(), ["VOLT: I am allocating myself as a tactical asset."])
	await get_tree().create_timer(0.8, false).timeout
	if take == _take and is_instance_valid(volt):
		volt.play(&"idle")


func _on_captain_defeated(_e: Node) -> void:
	phase = 3
	lance_alive = false
	bar.say("RELAY UNGUARDED")
	for s in _blades:
		if is_instance_valid(s) and s.state != Enemy.State.DEAD:
			s.passive = true
			s.stagger(2.0)
	StoryCaption.hush(get_tree())
	# Whoever hadn't turned up yet does now: the scene needs all four.
	if not is_instance_valid(kuro):
		kuro = CrewCameo.drop_in(get_parent(), KURO, Vector2(arena_right - 140.0, floor_y), -1, KURO_RIM)
	if not is_instance_valid(volt):
		volt = CrewCameo.drop_in(get_parent(), VOLT, Vector2(arena_left + 70.0, floor_y), 1, CYAN)
		if _lance_model:
			_lance_model.visible = false
	StoryCaption.say(get_tree(), [
		"KURO: Those enforcers were running stolen Ash-Veil reflex ware. I'm taking it back. In pieces.",
		"RENJI: Ash-Veil. Thought Voss wiped your clan out.",
		"KURO: He missed one.",
		"VOLT: Subject Kuro: 98.4 percent combat efficiency, 0.0 percent social cooperation. Acceptable.",
		"KURO: Stay out of my line of fire.",
		"VOLT: Already calculated.",
	])
	await get_tree().create_timer(2.5, false).timeout
	bar.visible = false
	_open_arena()
	beaten.emit()


func _clear_fight() -> void:
	_take += 1
	lance_alive = false
	for node in [captain, kuro, volt] + _blades:
		if is_instance_valid(node):
			node.queue_free()
	_blades.clear()
	captain = null
	kuro = null
	volt = null
	if _lance_model:
		_lance_model.visible = true
	StoryCaption.hush(get_tree())


## Skip the fight (tests, or a save where it's done).
func mark_beaten() -> void:
	reset_fight()
	phase = 3
	if _lance_model:
		_lance_model.visible = false


func _draw() -> void:
	var t := _lance_clock - lance_interval
	if phase != 2 or not lance_alive or t < 0.0:
		return
	var locked := t >= AIM_TIME - LOCK_TIME
	var from := lance_point()
	var end := RailBeam.end_point(self, from, _aim, 1200.0)
	draw_line(from - global_position, end - global_position, Color(RED, 0.95 if locked else 0.4), 2.0 if locked else 1.0)
	draw_circle(from - global_position, 2.0 + 4.0 * t / AIM_TIME, Color(RED, 0.85))
