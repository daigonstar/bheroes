@tool
class_name ThirtyTwo
extends Node2D
## Runs Kuro's side mission, "Thirty-Two", from the Tailor's workshop to the high
## roof: the two fights, the box with the bell in it, the long hall that Kuro
## remembers twice (teaching Suzu, in the middle of the first fight, and the night
## Kuro wasn't there, at the box), and the last scene. The start of it (Kuro listening, Lio at the water tank) is in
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
## The scene that is remembering the hall just now.
var _telling: StoryScene


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_box = get_node(box_scene)
	_last = get_node(last_scene)
	_box.cue.connect(_on_hall_cue.bind(_box))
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
		tailor.scene.cue.connect(_on_fight_cue.bind(tailor))
		tailor.fight_reset.connect(_calm)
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


## The Tailor's fight stops for the hall, and starts again in red.
func _on_fight_cue(what: StringName, fight: TailorFight) -> void:
	match what:
		&"wear":
			Music.stop(1.2)
		&"back":
			_on_hall_cue(what, fight.scene)
			fight.frame_arena()
			_level._toast_time = 0.0  # they haven't been anywhere
			Music.stop(0.05)  # the shop's own music would come back with the shop
		&"rage":
			_level.hold_light(Color(0.78, 0.5, 0.54))
			_tint_lamps("", 1.0, Color(1.0, 0.1, 0.12))
			Music.play_from(fight.her_music, fight.her_music_from, 0.05)
		&"quiet":
			Music.stop(0.4)
			_calm()
		_:
			_on_hall_cue(what, fight.scene)


func _calm() -> void:
	_tint_lamps("", 1.0)
	_level.hold_light((get_node(workshop) as SideArea).ambient)


func _on_hall_cue(what: StringName, telling: StoryScene) -> void:
	_telling = telling
	match what:
		&"hall":
			_dim_the_hall(1.0)
			_wash_the_hall(Color.TRANSPARENT)
			_go(hall)
			_level.hold_light(Color(1.0, 0.88, 0.78))
		&"night":
			_dim_the_hall(0.22)
			_wash_the_hall(Color(0.02, 0.04, 0.12, 0.66))
			_level.hold_light(Color(0.3, 0.36, 0.56))
		&"raid":
			_dim_the_hall(0.8, Color(1.0, 0.16, 0.1))
			_wash_the_hall(Color(0.62, 0.05, 0.03, 0.5))
			_level.hold_light(Color(0.72, 0.2, 0.2))
			if not telling.skipped:
				Sfx.play(&"van_impact", -6.0)
				GameFeel.shake(3.0, 0.6)
		&"back":
			_dim_the_hall(1.0)
			_go(workshop)
			_level.hold_light((get_node(workshop) as SideArea).ambient)
		&"bell":
			if not telling.skipped:
				Sfx.play(&"small_bell")
		&"try", &"steps", &"quiet_steps":
			if not telling.skipped:
				_cross_the_hall(what)


## Suzu goes along the hall on her toes, with the little hop in it: the rig goes
## first, and she has to catch up. "try" doesn't get far.
func _cross_the_hall(how: StringName) -> void:
	var suzu := _telling._cast.get("SUZU") as Node2D
	if suzu == null:
		return
	var spr := suzu.get_node(^"Sprite") as AnimatedSprite2D
	var t := suzu.create_tween()
	var x := suzu.position.x
	for i in (5 if how == &"try" else 9):
		var hop := i % 3 == 2
		x += 46.0 if hop else 34.0
		var up := 13.0 if hop else 2.5
		var takes := 0.34 if how != &"try" else 0.24
		t.tween_callback(func() -> void: _telling._act("SUZU", &"rise" if hop else &"run"))
		t.tween_property(suzu, ^"position:x", x, takes).set_trans(Tween.TRANS_SINE)
		t.parallel().tween_property(spr, ^"position:y", -up, takes * 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.parallel().tween_property(spr, ^"position:y", 0.0, takes * 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD).set_delay(takes * 0.5)
		t.tween_callback(func() -> void:
			_telling._act("SUZU", &"idle")
			if how != &"quiet_steps":
				Sfx.play(&"small_bell", -12.0 if not hop else -6.0))
		t.tween_interval(0.12 if not hop else 0.28)
	if how == &"try":
		t.tween_callback(func() -> void:
			_telling._act("SUZU", &"knockdown")
			Sfx.play(&"land_hard")
			GameFeel.shake(1.5, 0.2))


## The lamps in the hall: out for the night, red for the raid.
func _dim_the_hall(to: float, color := Color.TRANSPARENT) -> void:
	_tint_lamps("long_hall", to, color)


## One colour over everything in the hall: the paper windows glow by themselves,
## so lamps alone can't make it night.
func _wash_the_hall(color: Color) -> void:
	var wash: StandardMaterial3D = null
	if color.a > 0.0:
		wash = StandardMaterial3D.new()
		wash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		wash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wash.albedo_color = color
	for mesh: MeshInstance3D in owner.find_child("long_hall", true, false).find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = wash


## Every lamp in one part of the 3D set, or in all of it.
func _tint_lamps(part: String, to: float, color := Color.TRANSPARENT) -> void:
	var where := owner.find_child(part, true, false) if part != "" else owner.get_node(^"Set3D")
	for light: Light3D in where.find_children("*", "Light3D", true, false):
		if not light.has_meta(&"lit"):
			light.set_meta(&"lit", light.light_energy)
			light.set_meta(&"color", light.light_color)
		light.light_color = color if color.a > 0.0 else light.get_meta(&"color")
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
		&"see":
			# For a moment it isn't Tam standing there.
			if not _last.skipped:
				var him := _last._cast.get("TAM") as Node2D
				if him:
					GameFeel.spark(him.get_parent(), him.position + Vector2(0, -36), Tailor.SUZU_LIGHT, 24)
		&"bell":
			if not _last.skipped:
				Sfx.play(&"small_bell")
		&"light":
			if not _last.skipped:
				Tailor.as_light(_last._cast["SUZU"])
		&"leave":
			if not _last.skipped:
				_run_the_hall()


## Suzu's goodbye: the whole hall, and out over the lights. No hop, and
## not a sound.
func _run_the_hall() -> void:
	var suzu := _last._cast["SUZU"] as Node2D
	_last._act("SUZU", &"run")
	SpriteSheet.keep_step(_last._sprite("SUZU"), 100.0)
	var t := suzu.create_tween()
	t.tween_property(suzu, ^"position:x", suzu.position.x - 260.0, 2.6)
	t.parallel().tween_property(suzu, ^"modulate:a", 0.0, 1.5).set_delay(1.1)
