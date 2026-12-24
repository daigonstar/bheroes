@tool
class_name GateSteps
extends Node2D
## Runs the Gate Steps (Sakura's side mission, "The Lamp at the Gate"): the lamp
## over the Kurogane gate, the fight on the terrace, waking Nao, and what is
## different there each time you come back. See docs/dev/hero-missions.md.
##
## Put this node on the terrace's floor, under the lamp. The people are Hollow
## nodes in the district's People folder; Nao and Teo are two of them.

const QUEST := &"lamp_at_gate"
const FOUGHT := &"gate_shepherd"
const AWAKE := &"gate_nao_awake"
## Soup left on the steps, the empty bowl taken back, and so on: each one shows
## the next time the ward is loaded, not at once.
const SOUP := &"gate_soup"
const BOWL := &"gate_bowl"
const PAPER := Color(1.0, 0.72, 0.4)

## How high the lamp hangs, and how far a light has to be from it to stay on.
@export var lamp_height := 176.0
@export var lamp_reach := 190.0
@export var dark := Color(0.3, 0.32, 0.46)
@export var people: NodePath
@export var nao: NodePath
@export var teo: NodePath
@export var fight: NodePath
## The scene where Nao wakes, played from the "clip" spot.
@export var waking: NodePath
@export var clip_spot: NodePath
@export var soup_spot: NodePath
@export var bowl_spot: NodePath
## Nao's clip, on the bottom step.
@export var clip_item: NodePath
@export_group("Arena")
@export var arena_left := 2700.0
@export var arena_right := 3600.0
@export var trigger_x := 2900.0

var _level: CinderWardLevel
var _area: SideArea
var _fight: ShepherdFight
var _nao: Hollow
var _teo: Hollow
var _scene: StoryScene
var _lit := true
var _fall := 0.0  # how far the lamp has come down
var _t := 0.0
var _soup_before := false
var _bowl_before := false
var _was_here := false


func _ready() -> void:
	queue_redraw()
	if Engine.is_editor_hint():
		return
	z_index = 1
	_soup_before = Party.has_mark(SOUP)
	_bowl_before = Party.has_mark(BOWL)
	_nao = get_node(nao)
	_teo = get_node(teo)
	_scene = get_node(waking)
	_scene.cue.connect(_on_cue)
	(get_node(clip_spot) as StorySpot).used.connect(_wake_nao)
	(get_node(soup_spot) as StorySpot).used.connect(_leave_soup)
	(get_node(bowl_spot) as StorySpot).used.connect(_take_bowl)
	_set_up.call_deferred()


func _set_up() -> void:
	var node := get_parent()
	while node and not node is CinderWardLevel:
		node = node.get_parent()
	_level = node as CinderWardLevel
	if _level == null:
		return
	_area = _level.area_at(global_position + Vector2(0, -20))
	# Whoever isn't along is on the radio.
	for s in owner.find_children("*", "Node2D", true, false):
		if s is StoryScene:
			s.lines = StoryCaption.for_crew(s.lines)
	_fight = get_node(fight)
	if finished():
		_put_out(true)
		_nao.wake("")
	var clip := get_node(clip_item) as ItemPickup
	if is_instance_valid(clip) and not (_bowl_before and finished()):
		clip.visible = false
		clip.process_mode = Node.PROCESS_MODE_DISABLED
	if Party.has_mark(FOUGHT):
		_fight.queue_free()
		return
	# A fight works in the stage's own coordinates, so it has to stand in the stage.
	var from := global_position - position
	_fight.reparent(_level, false)
	_fight.position = Vector2.ZERO
	_fight.arena_left = from.x + arena_left
	_fight.arena_right = from.x + arena_right
	_fight.trigger_x = from.x + trigger_x
	_fight.floor_y = global_position.y
	_fight.teo = _teo
	for who: Hollow in get_node(people).get_children():
		var x := who.global_position.x
		if who != _nao and who != _teo and x > _fight.arena_left and x < _fight.arena_right:
			_fight.people.append(who)
	_fight.setup(_level.hero, _level.camera, _level.get_node(^"Set3D"))
	_fight.started.connect(func() -> void: _level.call(&"_set_rim", _fight.shepherd))
	_fight.music_cue.connect(func(at: float) -> void:
		if at < 0.0:
			Music.stop(1.0)
		else:
			Music.play_from(_fight.music, at, 0.25))
	_fight.beaten.connect(func() -> void:
		Music.play(_area.music, 2.0)
		Saves.request())
	_fight.fight_reset.connect(func() -> void: Music.play(_area.music, 1.5))


static func finished() -> bool:
	return Party.has_mark(AWAKE)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _level == null:
		return
	_t += delta
	queue_redraw()
	var here := _level.side_area == _area and _area != null
	if here != _was_here:
		_was_here = here
		# Keeps feet on the steps on the way down.
		_level.hero.floor_snap_length = 9.0 if here else 1.0
	var sakura := Party.in_pair(&"sakura")
	(get_node(clip_spot) as StorySpot).active = Party.has_mark(FOUGHT) and not finished() and sakura and not StoryScene.showing
	(get_node(soup_spot) as StorySpot).active = finished() and not StoryScene.showing and sakura and not Party.has_mark(SOUP)
	(get_node(bowl_spot) as StorySpot).active = finished() and _soup_before and not Party.has_mark(BOWL)


# ------------------------------------------------------------------ Nao

func _wake_nao() -> void:
	if finished() or _scene.playing:
		return
	Music.stop(2.0)
	await _scene.play(_level.hero)
	Party.finish_quest(QUEST)
	Saves.request()
	Music.play(_area.music, 3.0)


func _on_cue(what: StringName) -> void:
	match what:
		&"stage":
			# Sakura talks to Nao whoever is leading; the other one keeps out of it.
			var other := &""
			for id in Party.pair:
				if id != &"sakura":
					other = id
			if _scene.skipped:
				return
			_level.hero.visible = false
			_scene._put("SAKURA", "sakura", Vector2(118, 0), &"idle", true)
			if other != &"":
				_scene._put("OTHER", String(other), Vector2(-190, 0), &"idle", false)
		&"wake":
			_nao.wake("")
		&"look":
			_nao.sprite.flip_h = false  # to Sakura
		&"teo":
			_nao.sprite.flip_h = true
		&"lamp":
			if not _scene.skipped:
				_scene._act("SAKURA", &"rising")
				await get_tree().create_timer(0.25, false).timeout
			_put_out()
			await get_tree().create_timer(0.7, false).timeout
			_scene._act("SAKURA", &"idle")
		&"unstage":
			for who in ["SAKURA", "OTHER"]:
				_scene._gone(who, false)


## Down comes the lamp, and the stair is dark for the first time in three years.
func _put_out(at_once := false) -> void:
	if not _lit:
		return
	_lit = false
	_area.ambient = dark
	if _level.side_area == _area:
		_level.call(&"_enter_area", _area)
		_level.set(&"_ambient_target", dark)
	if at_once:
		_fall = 1.0
		_dim(0.0)
		return
	Sfx.play(&"turret_cut")
	var t := create_tween()
	t.tween_property(self, ^"_fall", 1.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		Sfx.play(&"land_hard")
		GameFeel.shake(2.0, 0.2))
	create_tween().tween_method(_dim, 1.0, 0.0, 0.7)


## The gate's own lights, in the 3D set and on the sprites, down to a share of
## what they were.
func _dim(share: float) -> void:
	var at := global_position + Vector2(0, -lamp_height)
	var set_3d := owner.get_node(^"Set3D") as Node3D
	var lights := owner.find_children("*", "PointLight2D", true, false)
	lights.append_array(set_3d.find_children("*", "OmniLight3D", true, false))
	for light in lights:
		var spot: Vector2 = (light as Node2D).global_position if light is Node2D else \
			Vector2((light as Node3D).global_position.x, -(light as Node3D).global_position.y) * 40.0
		if spot.distance_to(at) > lamp_reach:
			continue
		if not light.has_meta(&"full"):
			light.set_meta(&"full", light.get(&"energy") if light is Node2D else light.get(&"light_energy"))
		light.set(&"energy" if light is Node2D else &"light_energy", float(light.get_meta(&"full")) * share)


# ------------------------------------------------------------------ afterwards

func _leave_soup() -> void:
	Party.mark(SOUP)
	StoryCaption.say(get_tree(), StoryCaption.for_crew([
		"SAKURA: It's Subaru's. It's the one with the egg. I'm just going to put it here, and then I'm going to go.",
	]))
	Saves.request()


func _take_bowl() -> void:
	Party.mark(BOWL)
	StoryCaption.say(get_tree(), StoryCaption.for_crew([
		"SAKURA: It's empty. ...It's been washed. In the rain, I think.",
	]))
	Saves.request()


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	if Engine.is_editor_hint():
		StageDraw.label(self, Vector2(-40, -lamp_height - 40), "the lamp", PAPER)
		draw_circle(Vector2(0, -lamp_height), 18.0, Color(PAPER, 0.5))
		return
	_draw_lamp()
	if finished():
		_draw_blankets()
		if Party.has_mark(SOUP) and not Party.has_mark(BOWL):
			_draw_bowl(to_local((get_node(bowl_spot) as Node2D).global_position), not _soup_before)


## A paper lantern as tall as a child, with the House's flower on it.
func _draw_lamp() -> void:
	var swing := sin(_t * 1.1) * 0.03 if _lit else 0.0
	var at := Vector2(0, lerpf(-lamp_height, -22.0, _fall))
	draw_set_transform(at, swing if _fall < 1.0 else 1.35, Vector2.ONE)
	if _lit:
		var flicker := 1.0 + 0.04 * sin(_t * 9.0) + 0.03 * sin(_t * 23.0)
		for i in 5:
			draw_circle(Vector2.ZERO, (34.0 + i * 15.0) * flicker, Color(1.0, 0.6, 0.28, 0.055))
	if _fall <= 0.0:
		draw_line(Vector2(0, -30), Vector2(0, -62), Color(0.1, 0.07, 0.09), 2.0)
	for k in 13:
		var y := -24.0 + k * 4.0
		var w := 9.0 + 13.0 * sqrt(maxf(1.0 - pow((y + 1.0) / 28.0, 2.0), 0.0))
		var c := PAPER.lerp(Color(1.0, 0.93, 0.76), 1.0 - absf(y) / 26.0) if _lit else Color(0.34, 0.29, 0.31)
		draw_rect(Rect2(-w, y, w * 2.0, 4.0), c)
		draw_rect(Rect2(-w, y + 3.0, w * 2.0, 1.0), c.darkened(0.28))
		draw_rect(Rect2(w * 0.55, y, w * 0.45, 4.0), Color(0.5, 0.16, 0.1, 0.22))
	var ink := Color(0.52, 0.12, 0.14) if _lit else Color(0.2, 0.13, 0.15)
	for i in 5:
		draw_circle(Vector2.UP.rotated(TAU * i / 5.0) * 6.5, 4.2, ink)
	draw_circle(Vector2.ZERO, 2.0, PAPER if _lit else Color(0.34, 0.29, 0.31))
	for y in [-29.0, 25.0]:
		draw_rect(Rect2(-11, y, 22, 5), Color(0.11, 0.07, 0.09))
		draw_rect(Rect2(-11, y, 22, 1), Color(0.42, 0.28, 0.2))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Somebody has been round with blankets: the first thing Nao did.
func _draw_blankets() -> void:
	var colors: Array[Color] = [Color(0.44, 0.24, 0.27), Color(0.25, 0.33, 0.45), Color(0.46, 0.4, 0.28), Color(0.27, 0.38, 0.33)]
	var i := 0
	for who: Hollow in get_node(people).get_children():
		i += 1
		if who == _nao:
			continue
		var k := who.scale.y
		var at := to_local(who.global_position)
		var c := colors[(i * 7) % colors.size()]
		var way := -1.0 if who.sprite.flip_h else 1.0
		var pts := PackedVector2Array()
		for p: Vector2 in [Vector2(-4, -57), Vector2(5, -56), Vector2(10, -50), Vector2(11, -36), Vector2(13, -24), Vector2(7, -22), Vector2(1, -25),
				Vector2(-5, -21), Vector2(-12, -23), Vector2(-12, -38), Vector2(-10, -51)]:
			pts.append(at + p * Vector2(way, 1.0) * k)
		draw_colored_polygon(pts, c)
		draw_polyline(pts + PackedVector2Array([pts[0]]), c.darkened(0.6), 1.0)
		for fold: Array in [[Vector2(-5, -50), Vector2(-7, -26)], [Vector2(2, -50), Vector2(1, -29)], [Vector2(7, -46), Vector2(8, -27)]]:
			draw_line(at + fold[0] * Vector2(way, 1.0) * k, at + fold[1] * Vector2(way, 1.0) * k, c.darkened(0.3), 1.0)
		draw_line(pts[0], pts[2], c.lightened(0.25), 1.0)


func _draw_bowl(at: Vector2, full: bool) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2(-9, -8), at + Vector2(9, -8), at + Vector2(5, 0), at + Vector2(-5, 0)]), Color(0.62, 0.2, 0.18))
	draw_rect(Rect2(at + Vector2(-9, -9), Vector2(18, 2)), Color(0.9, 0.78, 0.6))
	if full:
		draw_rect(Rect2(at + Vector2(-7, -9), Vector2(14, 1)), Color(1.0, 0.86, 0.45))
		for i in 3:
			var x := (i - 1) * 4.0 + sin(_t * 2.0 + i) * 1.5
			draw_line(at + Vector2(x, -13), at + Vector2(x + 1.0, -20.0 - i), Color(1, 1, 1, 0.22), 1.0)
