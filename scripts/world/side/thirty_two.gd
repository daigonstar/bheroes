@tool
class_name ThirtyTwo
extends Node2D
## Runs Kuro's side mission, "Thirty-Two", from the Tailor's workshop to the high
## roof: the two fights, the box with the bell in it, the hall in the memory, and
## the last scene. The start of it (Kuro listening, Lio at the water tank) is in
## scenes/levels/ward7.tscn. See docs/dev/hero-missions.md.
##
## Put this node in the corner of its scene. Distances count from there.

const QUEST := &"thirty_two"
const FITTED := &"tw_tailor"
const BELL := &"tw_bell"
const DONE := &"tw_done"
const REWARD := &"suzus_bell"

@export var workshop: NodePath
@export var hall: NodePath
@export var roof: NodePath
@export var tailor_fight: NodePath
@export var tam_fight: NodePath
@export var box: NodePath
@export var box_scene: NodePath
@export var last_scene: NodePath
@export_group("The Tailor's floor")
@export var floor_left := 2300.0
@export var floor_right := 3240.0
@export var floor_trigger := 2440.0
@export_group("The high roof")
@export var roof_y := 3400.0
@export var roof_left := 240.0
@export var roof_right := 1180.0
@export var roof_trigger := 330.0

var _level: CinderWardLevel
var _tam: TamFight
var _box: StoryScene
var _last: StoryScene
var _night := false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_box = get_node(box_scene)
	_last = get_node(last_scene)
	_box.cue.connect(_on_box_cue)
	_last.cue.connect(_on_last_cue)
	(get_node(box) as StorySpot).used.connect(_open_box)
	_set_up.call_deferred()


func _set_up() -> void:
	_level = SideFight.stage_of(self)
	if _level == null:
		return
	var from := global_position
	var tailor := get_node(tailor_fight) as TailorFight
	if Party.has_mark(FITTED):
		tailor.queue_free()
	else:
		SideFight.move_in(tailor, _level, get_node(workshop), from, floor_left, floor_right, floor_trigger, from.y, tailor.music)
		tailor.started.connect(func() -> void: _level.call(&"_set_rim", tailor.tailor))
	_tam = get_node(tam_fight)
	if Party.has_mark(DONE):
		_tam.queue_free()
		return
	SideFight.move_in(_tam, _level, get_node(roof), from, roof_left, roof_right, roof_trigger, from.y + roof_y, _tam.music)
	_tam.started.connect(func() -> void: _level.call(&"_set_rim", _tam.tam))
	_tam.beaten.connect(_finish)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	(get_node(box) as StorySpot).active = Party.has_mark(FITTED) and not Party.has_mark(BELL) and not StoryScene.showing


# ------------------------------------------------------------------ the box

func _open_box() -> void:
	if Party.has_mark(BELL) or _box.playing:
		return
	Music.stop(1.5)
	await _box.play(_level.hero)
	_go(workshop)
	Saves.request()


func _on_box_cue(what: StringName) -> void:
	match what:
		&"hall":
			_night = false
			_dim_the_hall(1.0)
			_go(hall)
			_level.hold_light(Color(0.66, 0.56, 0.5))
		&"night":
			_night = true
			_dim_the_hall(0.22)
			_level.hold_light(Color(0.3, 0.36, 0.56))
		&"back":
			_go(workshop)
			_level.hold_light((get_node(workshop) as SideArea).ambient)
		&"bell":
			if not _box.skipped:
				Sfx.play(&"small_bell")
		&"steps":
			if not _box.skipped:
				_cross_the_hall()


## Suzu goes the length of the hall on her toes, with the little hop in it.
func _cross_the_hall() -> void:
	var suzu := _box._cast.get("SUZU") as Node2D
	if suzu == null:
		return
	var spr := suzu.get_node(^"Sprite") as Node2D
	var t := suzu.create_tween()
	var x := suzu.position.x
	for i in 9:
		var hop := i % 3 == 2
		x += 46.0 if hop else 34.0
		var up := 11.0 if hop else 2.5
		t.tween_property(suzu, ^"position:x", x, 0.34).set_trans(Tween.TRANS_SINE)
		t.parallel().tween_property(spr, ^"position:y", -up, 0.17).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.parallel().tween_property(spr, ^"position:y", 0.0, 0.17).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD).set_delay(0.17)
		if not _night:
			t.tween_callback(func() -> void: Sfx.play(&"small_bell", -8.0 if not hop else -14.0))
		t.tween_interval(0.12 if not hop else 0.3)


## The lamps in the hall are out when she does it.
func _dim_the_hall(to: float) -> void:
	for light: Light3D in owner.find_child("long_hall", true, false).find_children("*", "Light3D", true, false):
		if not light.has_meta(&"lit"):
			light.set_meta(&"lit", light.light_energy)
		light.light_energy = light.get_meta(&"lit") * to


## The camera's limits and the lights of another part of this scene.
func _go(where: NodePath) -> void:
	var area := get_node(where) as SideArea
	_level.call(&"_enter_area", area, _level.hero.global_position)


# ------------------------------------------------------------------ the last scene

func _finish() -> void:
	Music.stop(2.5)
	await _last.play(_level.hero)
	_tam.leave()
	Party.give(REWARD)
	Party.finish_quest(QUEST)
	Saves.request()
	Music.play((get_node(roof) as SideArea).music, 4.0)


func _on_last_cue(what: StringName) -> void:
	match what:
		&"stage":
			_tam.leave()
			_level.hero.visible = false
		&"cut":
			if _last.skipped:
				return
			Sfx.play(&"turret_cut")
			GameFeel.hitstop(0.2)
			var tam := _last._cast.get("TAM") as Node2D
			if tam:
				AttackFx.impact(tam.get_parent(), tam.position + Vector2(0, -44), Tam.AMBER, 46.0)
				for i in 5:
					GameFeel.spark(tam.get_parent(), tam.position + Vector2(0, -60 + i * 12), Tam.AMBER, 12)
		&"bell":
			if not _last.skipped:
				Sfx.play(&"small_bell")
