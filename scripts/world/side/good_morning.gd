@tool
class_name GoodMorning
extends Node2D
## Runs Volt's side mission, "Good Morning, Nine", in the shop and the android
## works under the Silver Arcade: the fight with Ten, the drawer with Volt's
## first year in it, waking Edda, and the lights going out. The start of it is at
## the crossing in scenes/levels/city_centre.tscn. See docs/dev/hero-missions.md.
##
## Put this node in the corner of its scene. Distances count from there.

const QUEST := &"good_morning_nine"
const STOPPED := &"gn_ten"
const WATCHED := &"gn_morning"
const REWARD := &"eddas_brush"
const MEMORY := Color(0.52, 0.9, 1.0)

@export var works: NodePath
@export var first_year: NodePath
@export var ten_fight: NodePath
@export var drawer: NodePath
@export var drawer_scene: NodePath
@export var edda: NodePath
@export var edda_spot: NodePath
@export var last_scene: NodePath
@export var set_3d: NodePath
@export_group("The Records room")
@export var works_y := 1400.0
@export var records_left := 3580.0
@export var records_right := 4480.0
@export var records_trigger := 3700.0

var _level: CinderWardLevel
var _drawer: StoryScene
var _last: StoryScene
var _air: Environment
var _air_energy := 1.0
var _moon: DirectionalLight3D
var _moon_energy := 1.0
var _light_left := 1.0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_drawer = get_node(drawer_scene)
	_last = get_node(last_scene)
	_drawer.cue.connect(_on_drawer_cue)
	_last.cue.connect(_on_last_cue)
	(get_node(drawer) as StorySpot).used.connect(_open_drawer)
	(get_node(edda_spot) as StorySpot).used.connect(_wake_edda)
	_set_up.call_deferred()


func _set_up() -> void:
	_level = SideFight.stage_of(self)
	if _level == null:
		return
	var world := _level.find_children("*", "WorldEnvironment", true, false)
	if world:
		_air = (world[0] as WorldEnvironment).environment.duplicate()
		(world[0] as WorldEnvironment).environment = _air
		_air_energy = _air.ambient_light_energy
	var moons := _level.find_children("*", "DirectionalLight3D", true, false)
	if moons:
		_moon = moons[0]
		_moon_energy = _moon.light_energy
	var from := global_position
	var fight := get_node(ten_fight) as TenFight
	if Party.has_mark(STOPPED):
		fight.queue_free()
	else:
		SideFight.move_in(fight, _level, get_node(works), from, records_left, records_right, records_trigger, from.y + works_y, fight.music)
		fight.started.connect(func() -> void: _level.call(&"_set_rim", fight.ten))
	if Party.quests_done.has(QUEST):
		get_node(edda).queue_free()
		_lights(0.16)
		_ground_the_checkers()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _air:  # the light in the air is the whole ward's, so only dim it down here
		var here := _level.side_area != null and _level.side_area == get_node(works)
		var left := _light_left if here else 1.0
		_air.ambient_light_energy = move_toward(_air.ambient_light_energy, _air_energy * left, delta * 0.9)
		if _moon:
			_moon.light_energy = move_toward(_moon.light_energy, _moon_energy * left, delta * 0.9)
	var quiet := not StoryScene.showing
	(get_node(drawer) as StorySpot).active = quiet and Party.has_mark(STOPPED) and not Party.has_mark(WATCHED)
	(get_node(edda_spot) as StorySpot).active = quiet and Party.has_mark(WATCHED) and not Party.quests_done.has(QUEST)


# ------------------------------------------------------------------ drawer nine

func _open_drawer() -> void:
	if Party.has_mark(WATCHED) or _drawer.playing:
		return
	Music.stop(1.5)
	await _drawer.play(_level.hero)
	_go(works)
	Saves.request()


func _on_drawer_cue(what: StringName) -> void:
	match what:
		&"memory":
			_go(first_year)
			_level.hold_light((get_node(first_year) as SideArea).ambient)
		&"awake":
			# The visor comes on. Nobody had seen it do that by itself before.
			var x := _drawer._cast.get("NINE") as Node2D
			if x:
				var at := x.position - _drawer.global_position
				_drawer._gone("NINE")
				_drawer._put("NINE", "volt", at, &"idle", true)
				if not _drawer.skipped:
					Sfx.play(&"ui_accept")
					GameFeel.spark(x.get_parent(), x.position + Vector2(-6, -66), MEMORY, 14)
		&"back":
			_go(works)
			_level.hold_light((get_node(works) as SideArea).ambient)


func _go(where: NodePath) -> void:
	_level.call(&"_enter_area", get_node(where), _level.hero.global_position)


# ------------------------------------------------------------------ Edda

func _wake_edda() -> void:
	if Party.quests_done.has(QUEST) or _last.playing:
		return
	Music.stop(2.5)
	await _last.play(_level.hero)
	_lights(0.16)
	if is_instance_valid(get_node_or_null(edda)):
		get_node(edda).queue_free()
	Party.give(REWARD)
	Party.finish_quest(QUEST)
	Saves.request()
	Music.play((get_node(works) as SideArea).music, 4.0)


func _on_last_cue(what: StringName) -> void:
	match what:
		&"company":
			_stand_by()
		&"give":
			if not _last.skipped:
				_give_them_back()
		&"wake":
			var who := get_node(edda) as Hollow
			who.wake("")
			who.sprite.play(&"idle")
		&"up":  # from here on it's the actor
			get_node(edda).visible = false
		&"left":
			_last._gone("RENJI")
			_last._gone("SAKURA")
			_last._gone("KURO")
			_ground_the_checkers()
		&"lights_1", &"lights_2", &"lights_3", &"lights_4":
			Sfx.play(&"turret_cut", -10.0)
			_lights([0.6, 0.4, 0.26, 0.16][int(String(what).right(1)) - 1])


## Whoever came along stands a little way off.
func _stand_by() -> void:
	for h in Party.pair:
		if h != &"volt":
			_last._put(String(h).to_upper(), String(h), Vector2(190, 0), &"idle", true)


## 412 mornings, going across.
func _give_them_back() -> void:
	var volt := _last._cast.get("VOLT") as Node2D
	var to := get_node(edda) as Node2D
	if volt == null:
		return
	Sfx.play(&"overcharge", -8.0)
	for i in 82:
		var mote := Polygon2D.new()
		var s := randf_range(1.0, 2.2)
		mote.polygon = PackedVector2Array([Vector2(0, -s), Vector2(s, 0), Vector2(0, s), Vector2(-s, 0)])
		mote.color = MEMORY.lerp(Color(1.0, 0.86, 0.6), randf() * 0.7)
		mote.z_index = 20
		mote.modulate.a = 0.0
		_level.add_child(mote)
		var a := volt.global_position + Vector2(randf_range(-4, 10), randf_range(-70, -50))
		var b := to.global_position + Vector2(randf_range(-6, 6), randf_range(-60, -36))
		var lift := randf_range(10.0, 58.0)
		var t := mote.create_tween()
		t.tween_interval(i * 0.034)
		t.tween_property(mote, ^"modulate:a", 1.0, 0.1)
		t.parallel().tween_method(func(k: float) -> void:
			mote.global_position = a.lerp(b, k) + Vector2(0, -sin(k * PI) * lift), 0.0, 1.0, randf_range(0.9, 1.4)).set_trans(Tween.TRANS_SINE)
		t.tween_property(mote, ^"modulate:a", 0.0, 0.15)
		t.tween_callback(mote.queue_free)


## Nobody is left to check, so nothing flies.
func _ground_the_checkers() -> void:
	var box := (get_node(works) as SideArea).rect()
	for enemy: Node2D in get_tree().get_nodes_in_group(&"cinder_enemy"):
		if box.has_point(enemy.global_position):
			enemy.queue_free()


## How much of the works' light is left (1: all of it).
func _lights(left: float) -> void:
	_light_left = left
	var from := -(works_y - 460.0) / 40.0
	var to := -(works_y + 120.0) / 40.0
	for light in (get_node(set_3d) as Ps1Set).lamps:
		var y := (light.get_parent() as Node3D).position.y
		if y > from or y < to:
			continue
		if not light.has_meta(&"lit"):
			light.set_meta(&"lit", light.light_energy)
		light.light_energy = light.get_meta(&"lit") * left
	var area := get_node(works) as SideArea
	if not area.has_meta(&"lit"):
		area.set_meta(&"lit", area.ambient)
	area.ambient = (area.get_meta(&"lit") as Color).lerp(Color(0.34, 0.38, 0.56), 1.0 - left)
	if _level and _level.side_area == area:
		_level.hold_light(area.ambient)
