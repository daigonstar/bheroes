@tool
class_name StoryScene
extends Node2D
## A cutscene played inside the game, where the hero is: film bars, one line at
## a time, the hero standing still. A / Enter moves a line on, Esc / Start skips
## the rest. Place it on the floor where it should happen. It plays once, the
## first time the hero walks past it.
##
## Everything that happens is one list, Lines, in the Inspector. An entry is
## either something said ("RENJI: We go quick.") or a stage direction, which
## starts with @. Positions are game pixels from this node (40 = 1 metre; up is
## minus). The full list, with examples, is in docs/dev/cutscenes.md:
##   @cast NAME sheet x [y] [animation] [left]   put someone on stage
##   @walk NAME x [speed]     @act NAME animation     @face NAME left / right
##   @drop NAME x [y]         @leap NAME x y seconds  @gone NAME
##   @fly NAME x y seconds    @clear distance (enemies that near are out of sight until the end)
##   @camera x y seconds      @camera hero            @fade out / in seconds
##   @follow NAME (the camera goes along with them until the next @camera)
##   @hero x [left]           @hide hero              @wait seconds
##   @cue name (tells the fight or place that plays the scene)
##   @film name   a StoryFilm: shots of places far away (scenes/story/<name>.tscn)
##   @sound event   @music track   @shake strength seconds
##   @mark id   @join hero (they are in the party from now on)
## A plus means "and carry on meanwhile": "@walk+ KURO 120".
## "?mark " or "!mark " in front: only if that has, or hasn't, happened.
##
## (For words over the action, use a StoryBeat. For a scene that goes somewhere
## else, use a MemoryScene.)
##
## Fights can use one too: add it from code, then await hold(), say() and
## release(). See ignis_duel.gd.

signal finished
## "@cue name": the script that plays this scene does something of its own here.
signal cue(what: StringName)

## Where @cast looks for a sheet: a folder in one of these.
const SHEET_DIRS := ["res://assets/heroes/", "res://assets/npcs/", "res://assets/enemies/"]
const FLASH_SHADER := preload("res://shaders/hit_flash.gdshader")
const RIM := Color(0.78, 0.74, 1.0, 0.8)
const WALK_SPEED := 120.0
## A hero this far past the node came from somewhere else, and doesn't set it off.
const REACH := 400.0
## What Freeze stops.
const FIGHTERS: Array[StringName] = [&"enemy", &"boss", &"boss_part"]

## Off: scenes with Opening ticked don't start by themselves (tests that begin
## at the start of a stage turn this off).
static var openings := true
## A cutscene is on somewhere.
static var showing := false

## Remembers that it has been seen.
@export var mark_id: StringName = &""
@export var lines := PackedStringArray():
	set(v):
		lines = v
		queue_redraw()
## For a scene right where the stage begins: the picture starts black, so the
## stage isn't seen before the scene fades in ("@fade in 1").
@export var opening := false
## Never starts by itself: a fight or another script plays it.
@export var by_hand := false
## Everyone fighting stands still until it's over.
@export var freeze := false
## Play it even if the mission has been finished already.
@export var after_clear := false
## Only once all of these have happened (Party.mark).
@export var needs_marks: Array[StringName] = []
## Only while this hero is one of the two out here.
@export var needs_hero: StringName = &""
## Somebody back at the bunker says their lines on the comm, and " | " and " || "
## pick who speaks (see StoryCaption). For places the crew can come back to in
## any pair.
@export var any_pair := false
@export_group("If something was found first")
## With this mark, the lines below are said too, before the last line.
@export var extra_mark: StringName = &""
@export var extra_lines := PackedStringArray()

var playing := false
var skipped := false

var _hero: HeroController
var _held: HeroInput
var _menu: Node
var _layer: CanvasLayer
var _bars: Array[ColorRect] = []
var _black: ColorRect
var _hint: Label
## The people put on stage with @cast, by name.
var _cast := {}
## What the camera follows during the scene, while it isn't the hero.
var _focus: Node2D
var _camera: GameCamera
## Who the camera goes along with (@follow), and how far from them it looks.
var _follow: Node2D
var _follow_from := Vector2.ZERO
var _look_ahead := 0.0
var _hud: CanvasItem
var _speaker := ""
var _run := 0
var _frozen := {}
var _hidden: Array[Node2D] = []


func _ready() -> void:
	if Engine.is_editor_hint() or not opening or not openings or not _wanted():
		return
	_build_layer()
	_black.color.a = 1.0
	await get_tree().process_frame
	# Only for someone starting here, not for a save further along.
	var hero := get_tree().get_first_node_in_group(&"hero") as HeroController
	if not playing and (hero == null or absf(hero.global_position.x - global_position.x) > 80.0):
		_layer.queue_free()


func _exit_tree() -> void:
	if playing:  # the stage was left in the middle: whatever was waiting stops
		showing = false
		playing = false


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or playing or by_hand or not _wanted() or (opening and not openings):
		return
	var hero := get_tree().get_first_node_in_group(&"hero") as HeroController
	if hero and _can_start(hero):
		play(hero)


func _process(_delta: float) -> void:
	if playing and Input.is_action_just_pressed(&"pause"):
		skipped = true
	if _focus and is_instance_valid(_follow):
		_focus.position = _follow.position + _follow_from


## Whether there is still something to show.
func _wanted() -> bool:
	for mark in needs_marks:
		if not Party.has_mark(mark):
			return false
	if needs_hero != &"" and not Party.in_pair(needs_hero):
		return false
	return not lines.is_empty() and not Party.has_mark(mark_id) and (after_clear or not StoryBeat.mission_over(self))


## Should it start now? A scene with its own rules can override this.
func _can_start(hero: HeroController) -> bool:
	var past := hero.global_position.x - global_position.x
	return past >= 0.0 and past < REACH and absf(hero.global_position.y - global_position.y) < 120.0 \
			and hero.is_on_floor() and hero.state == HeroController.State.MOVE


## The whole scene. Tests can await it.
func play(hero: HeroController) -> void:
	Party.mark(mark_id)
	hold(hero)
	var all := lines.duplicate()
	if extra_mark != &"" and Party.has_mark(extra_mark) and not all.is_empty():
		var last := all[all.size() - 1]
		all.remove_at(all.size() - 1)
		all.append_array(extra_lines)
		all.append(last)
	await perform(StoryCaption.for_crew(all) if any_pair else all)
	if skipped and (_focus or not _cast.is_empty()):
		# Things have moved: hide the jump back.
		await _fade(1.0, 0.15)
		release()
		await _fade(0.0, 0.3)
	else:
		release()
	finished.emit()


# ------------------------------------------------------------------ building blocks

## The hero stops and listens: no buttons reach them until release().
func hold(hero: HeroController) -> void:
	if playing:
		return
	playing = true
	showing = true
	skipped = false
	_hero = hero
	_held = hero.input
	hero.input = HeroInput.new()
	hero.velocity.x = 0.0
	hero._invulnerable = 999.0  # nothing already in the air hits someone who can't move
	_menu = hero.get_parent().get_node_or_null(^"UI/EquipMenu")
	if _menu:
		_menu.process_mode = Node.PROCESS_MODE_DISABLED  # Esc / Start skips instead
	_hud = hero.get_parent().get_node_or_null(^"UI/HUD") as CanvasItem
	if _hud:
		_hud.visible = false
	StoryCaption.hush(get_tree(), true)
	StoryCaption.hold_chat(get_tree(), true)
	if freeze:
		for group: StringName in FIGHTERS:
			for node in get_tree().get_nodes_in_group(group):
				if node.process_mode != Node.PROCESS_MODE_DISABLED and not node.is_ancestor_of(self):
					_frozen[node] = node.process_mode
					node.process_mode = Node.PROCESS_MODE_DISABLED
	_show_bars()


func release() -> void:
	if not playing:
		return
	playing = false
	showing = false
	_run += 1
	_speak("")
	StoryCaption.hold_chat(get_tree(), false)
	for who: Node2D in _cast.values():
		if is_instance_valid(who):
			who.queue_free()
	_cast.clear()
	for node: Variant in _frozen:
		if is_instance_valid(node):
			node.process_mode = _frozen[node]
	_frozen.clear()
	for enemy in _hidden:
		if is_instance_valid(enemy):
			enemy.visible = true
	_hidden.clear()
	if is_instance_valid(_hero):
		_hero.input = _held
		_hero._invulnerable = 0.6
		_hero.visible = true
	_camera_back()
	if is_instance_valid(_hud):
		_hud.visible = true
	if is_instance_valid(_menu):
		_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	if is_instance_valid(_layer):
		var old := _layer
		_hint.visible = false
		var t := create_tween().set_parallel()
		t.tween_property(_bars[0], ^"position:y", -30.0, 0.3)
		t.tween_property(_bars[1], ^"position:y", 360.0, 0.3)
		if not skipped:
			t.tween_property(_black, ^"color:a", 0.0, 0.3)
		t.chain().tween_interval(0.2)
		t.chain().tween_callback(old.queue_free)


## Plays entries one after another: what is said, and @ stage directions.
func perform(entries: PackedStringArray) -> void:
	for entry in StoryCaption.so_far(entries):
		if not playing:
			return
		if entry.begins_with("@"):
			await _direct(entry)
		elif not skipped:
			await say([entry])


## Shows lines one after another and waits for them.
func say(what: PackedStringArray, can_advance := true) -> void:
	for line in StoryCaption.so_far(what):
		if skipped or not playing:
			break
		StoryCaption.say(get_tree(), [line])
		_speak(StoryCaption.speaker_of(line))
		await get_tree().process_frame
		await get_tree().process_frame
		while playing and not skipped and StoryCaption.talking(get_tree()):
			if can_advance and Input.is_action_just_pressed(&"ui_accept"):
				StoryCaption.next(get_tree())
			await get_tree().process_frame
	_speak("")
	if skipped:
		StoryCaption.hush(get_tree(), true)


func wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0 and playing and not skipped:
		await get_tree().process_frame
		left -= get_process_delta_time()


# ------------------------------------------------------------------ stage directions

## One @ entry. When the scene is skipped only what lasts still happens: marks,
## music, and where the hero ends up.
func _direct(entry: String) -> void:
	var w := entry.substr(1).split(" ", false)
	if w.is_empty():
		return
	var verb := w[0]
	var meanwhile := verb.ends_with("+")
	verb = verb.trim_suffix("+")
	var who := w[1] if w.size() > 1 else ""
	match verb:
		"mark":
			Party.mark(StringName(who))
			return
		"join":
			Party.join(StringName(who))
			return
		"cue":
			cue.emit(StringName(who))
			return
		"music":
			Music.play(StringName(who), 1.0)
			return
		"hero":
			_hero.global_position.x = global_position.x + who.to_float()
			_hero.facing = -1 if w.has("left") else 1
			_hero.visible = true
			return
	if skipped:
		return
	match verb:
		"cast":
			_put(who, _text(w, 2), Vector2(_num(w, 3), _num(w, 4)), StringName(_text(w, 5, "idle")), w.has("left"))
		"walk":
			await _join(_walk.bind(who, global_position.x + _num(w, 2), _num(w, 3, WALK_SPEED)), meanwhile)
		"drop":
			await _join(_drop.bind(who, Vector2(_num(w, 2), _num(w, 3))), meanwhile)
		"leap":
			await _join(_leap.bind(who, Vector2(_num(w, 2), _num(w, 3)), _num(w, 4, 0.7)), meanwhile)
		"act":
			_act(who, StringName(_text(w, 2, "idle")))
		"face":
			_face(who, w.has("left"))
		"fly":
			await _join(_fly.bind(who, Vector2(_num(w, 2), _num(w, 3)), _num(w, 4, 1.0)), meanwhile)
		"gone":
			_gone(who)
		"clear":
			_clear(_num(w, 1, 700.0))
		"camera":
			if who == "hero":
				_camera_back()
			else:
				await _join(_pan.bind(Vector2(_num(w, 1), _num(w, 2)), _num(w, 3)), meanwhile)
		"follow":
			_follow = _cast.get(who) as Node2D
			if _follow and _focus == null:
				await _pan(_follow.position - global_position, 0.0)
				_follow = _cast.get(who) as Node2D
			if _follow:
				_follow_from = _focus.position - _follow.position
		"fade":
			await _join(_fade.bind(1.0 if who == "out" else 0.0, _num(w, 2, 0.5)), meanwhile)
		"hide":
			_hero.visible = false
		"wait":
			await wait(_num(w, 1, 1.0))
		"sound":
			Sfx.play(StringName(who))
		"film":
			await _film(who)
		"shake":
			GameFeel.shake(_num(w, 1, 2.0), _num(w, 2, 0.3))
		_:
			push_warning("%s: no stage direction called @%s" % [name, verb])


## Shots of somewhere else, over the stage. Skipping it only skips the film: the
## scene carries on from black, so follow it with "@fade in 1".
func _film(film_name: String) -> void:
	var path := "res://scenes/story/%s.tscn" % film_name
	if not ResourceLoader.exists(path):
		push_warning("%s: no film at %s" % [name, path])
		return
	var film := (load(path) as PackedScene).instantiate() as StoryFilm
	var weather := _hero.get_parent().get_node_or_null(^"Rain") as CanvasLayer
	if weather:
		weather.visible = false  # the stage's own rain; shots bring theirs
	_layer.add_child(film)
	_layer.move_child(film, _black.get_index() + 1)  # under the film bars
	if is_instance_valid(_hint):
		_hint.text = "ESC / START  skip"
	await film.play(self)
	if is_instance_valid(_hint):
		_hint.text = "ENTER / A  next     ESC / START  skip"
	_black.color.a = 1.0
	film.queue_free()
	if is_instance_valid(weather):
		weather.visible = true
	if playing:
		skipped = false


func _join(what: Callable, meanwhile: bool) -> void:
	if meanwhile:
		what.call()
	else:
		await what.call()


func _text(w: PackedStringArray, i: int, otherwise := "") -> String:
	return w[i] if i < w.size() and w[i] != "left" else otherwise


func _num(w: PackedStringArray, i: int, otherwise := 0.0) -> float:
	return w[i].to_float() if i < w.size() and w[i].is_valid_float() else otherwise


## Someone on stage: a sprite with its feet on this node's floor.
func _put(who: String, sheet_name: String, at: Vector2, anim: StringName, left: bool) -> void:
	var path := sheet_path(sheet_name)
	if path == "":
		push_warning("%s: no character sheet called %s" % [name, sheet_name])
		return
	_gone(who, false)
	_hide_double(path)
	var actor := Node2D.new()
	var spr := AnimatedSprite2D.new()
	spr.name = "Sprite"
	var base_sheet := SpriteSheet.load_sheet(path)
	var relaxed_path := sheet_path(sheet_name + "_hub")
	var relaxed_sheet := SpriteSheet.load_sheet(relaxed_path) if relaxed_path != "" else null
	var start_sheet := relaxed_sheet if relaxed_sheet else base_sheet
	start_sheet.apply_to(spr)
	actor.set_meta(&"base_sheet", base_sheet)
	if relaxed_sheet:
		actor.set_meta(&"relaxed_sheet", relaxed_sheet)
	actor.scale = Vector2.ONE * start_sheet.scale
	var mat := ShaderMaterial.new()
	mat.shader = FLASH_SHADER
	mat.set_shader_parameter(&"rim_color", RIM)
	spr.material = mat
	actor.add_child(spr)
	actor.position = global_position + at
	actor.z_index = 3
	_hero.get_parent().add_child(actor)
	_cast[who] = actor
	_act(who, anim)
	_face(who, left)


## The same person may be here already, helping in the fight this scene is part
## of (CrewCameo). They step out of the picture until the scene is over.
func _hide_double(path: String) -> void:
	for node in _hero.get_parent().get_children():
		var cameo := node as CrewCameo
		if cameo and cameo.sheet == path and cameo.visible:
			cameo.visible = false
			_hidden.append(cameo)


static func sheet_path(sheet_name: String) -> String:
	for dir: String in SHEET_DIRS:
		var path := dir + sheet_name + "/anims.json"
		if FileAccess.file_exists(path):
			return path
	return ""


## Walks (or runs, if that's all the sheet has) to a place in the stage, then stands.
func _walk(who: String, goal: float, speed := WALK_SPEED) -> void:
	var actor := _cast.get(who) as Node2D
	if actor == null:
		return
	_face(who, goal < actor.position.x)
	var walks := speed <= 90.0 and _has(actor, &"walk")
	_act(who, &"walk" if walks else &"run")
	SpriteSheet.keep_step(_sprite(who), speed, 1.0 if walks else clampf(speed / 170.0, 0.5, 1.2))
	await _move(actor, Vector2(goal, actor.position.y), absf(goal - actor.position.x) / maxf(speed, 1.0))
	if _cast.get(who) == actor:
		_act(who, &"idle")


## Falls in from above the picture.
func _drop(who: String, to: Vector2) -> void:
	var actor := _cast.get(who) as Node2D
	if actor == null:
		return
	var goal := global_position + to
	actor.position = goal + Vector2(0, -300)
	_act(who, &"fall")
	await _move(actor, goal, 0.42, Tween.EASE_IN)
	if _cast.get(who) != actor or skipped:
		return
	_act(who, &"land")
	GameFeel.shake(1.5, 0.15)
	Sfx.play_at(&"land", goal)
	await wait(0.18)
	if _cast.get(who) == actor:
		_act(who, &"idle")


## Jumps to a place in an arc.
func _leap(who: String, to: Vector2, seconds: float) -> void:
	var actor := _cast.get(who) as Node2D
	if actor == null:
		return
	var from := actor.position
	var goal := global_position + to
	_face(who, goal.x < from.x)
	Sfx.play_at(&"jump", from)
	var height := maxf(60.0, (from.y - goal.y) + 40.0)
	var age := 0.0
	var run := _run
	while age < seconds and not skipped and run == _run and is_instance_valid(actor):
		await get_tree().process_frame
		if not is_instance_valid(actor):
			return
		age = minf(age + get_process_delta_time(), seconds)
		var u := age / seconds
		actor.position = from.lerp(goal, u) + Vector2(0, -4.0 * height * u * (1.0 - u))
		_act(who, &"rise" if u < 0.4 else (&"apex" if u < 0.6 else &"fall"))


## Straight to a place through the air: thrusters, or a lift.
func _fly(who: String, to: Vector2, seconds: float) -> void:
	var actor := _cast.get(who) as Node2D
	if actor == null:
		return
	_act(who, &"apex")
	await _move(actor, global_position + to, seconds, Tween.EASE_OUT)


## Enemies nearby would stand in the picture: put them out of sight, and out of
## action, until the scene is over.
func _clear(distance: float) -> void:
	for node in get_tree().get_nodes_in_group(&"enemy"):
		var enemy := node as Node2D
		if enemy and enemy.visible and enemy.global_position.distance_to(global_position) < distance:
			enemy.visible = false
			_hidden.append(enemy)
			if not _frozen.has(enemy):
				_frozen[enemy] = enemy.process_mode
				enemy.process_mode = Node.PROCESS_MODE_DISABLED


## Leaves the stage in a puff of smoke.
func _gone(who: String, smoke := true) -> void:
	var actor := _cast.get(who) as Node2D
	_cast.erase(who)
	if not is_instance_valid(actor):
		return
	if smoke:
		Sfx.play_at(&"dodge", actor.position)
		GameFeel.spark(actor.get_parent(), actor.position + Vector2(0, -34), Color(0.32, 0.22, 0.42), 26)
		GameFeel.spark(actor.get_parent(), actor.position + Vector2(0, -20), Color(0.75, 0.2, 0.3), 12)
	actor.queue_free()


func _act(who: String, anim: StringName) -> void:
	var actor := _cast.get(who) as Node2D
	var spr := _sprite(who)
	if actor == null or spr == null:
		return
	var relaxed := actor.get_meta(&"relaxed_sheet", null) as SpriteSheet
	var base := actor.get_meta(&"base_sheet", null) as SpriteSheet
	var target: SpriteSheet = null
	if relaxed and relaxed.frames.has_animation(anim):
		target = relaxed
	elif base and base.frames.has_animation(anim):
		target = base
	if target and spr.sprite_frames != target.frames:
		var flipped := spr.scale.x < 0.0
		target.apply_to(spr)
		spr.scale.x = -1.0 if flipped else 1.0
		actor.scale = Vector2.ONE * target.scale
	if not spr.sprite_frames.has_animation(anim):
		anim = &"idle" if spr.sprite_frames.has_animation(&"idle") else StringName(spr.sprite_frames.get_animation_names()[0])
	spr.speed_scale = 1.0
	if spr.animation != anim or not spr.is_playing():
		spr.play(anim)


func _face(who: String, left: bool) -> void:
	var spr := _sprite(who)
	if spr:
		spr.scale.x = -1.0 if left else 1.0


## Called with a name when that person starts a line, and with "" at the end.
## Anyone on stage with a standing talk animation (or talk) uses it while they speak.
func _speaking(who: String) -> void:
	for other: String in _cast:
		var spr := _sprite(other)
		if spr == null:
			continue
		var talk := &"talk_stand" if spr.sprite_frames.has_animation(&"talk_stand") else &"talk"
		if spr.sprite_frames.has_animation(talk):
			if other == who and spr.animation == &"idle":
				spr.play(talk)
			elif other != who and spr.animation == talk:
				spr.play(&"idle")


func _speak(who: String) -> void:
	if who != _speaker:
		_speaker = who
		_speaking(who)


func _sprite(who: String) -> AnimatedSprite2D:
	var actor := _cast.get(who) as Node2D
	return actor.get_node(^"Sprite") as AnimatedSprite2D if is_instance_valid(actor) else null


func _has(actor: Node2D, anim: StringName) -> bool:
	return (actor.get_node(^"Sprite") as AnimatedSprite2D).sprite_frames.has_animation(anim)


func _move(what: Node2D, to: Vector2, seconds: float, easing := -1) -> void:
	if seconds <= 0.0:
		what.position = to
		return
	var t := what.create_tween()
	var step := t.tween_property(what, ^"position", to, seconds)
	if easing >= 0:
		step.set_trans(Tween.TRANS_QUAD).set_ease(easing)
	while t.is_valid() and t.is_running() and not skipped and playing:
		await get_tree().process_frame
	if t.is_valid():
		t.kill()


## The camera leaves the hero for a place. 0 seconds is a cut.
func _pan(to: Vector2, seconds: float) -> void:
	_follow = null
	_camera = get_tree().get_first_node_in_group(&"game_camera") as GameCamera
	if _camera == null:
		return
	if _focus == null:
		_focus = Node2D.new()
		_focus.position = _camera.get_screen_center_position() + Vector2(0, 40)  # it looks 40 px above its target
		_hero.get_parent().add_child(_focus)
		_look_ahead = _camera.look_ahead
		_camera.look_ahead = 0.0
		_camera.target = _focus
		_camera.position_smoothing_enabled = false
	var goal := global_position + to
	if seconds <= 0.0:
		_focus.position = goal
		_camera.snap_to_target()
		return
	await _move(_focus, goal, seconds, Tween.EASE_IN_OUT)


func _camera_back() -> void:
	_follow = null
	if _focus == null:
		return
	_focus.queue_free()
	_focus = null
	_camera.target = _hero
	_camera.look_ahead = _look_ahead
	_camera.position_smoothing_enabled = true
	if skipped or _camera.global_position.distance_to(_hero.global_position) > 700.0:
		_camera.snap_to_target()


func _fade(to: float, seconds: float) -> void:
	if not is_instance_valid(_black):
		return
	var t := create_tween()
	t.tween_property(_black, ^"color:a", to, seconds)
	await t.finished


# ------------------------------------------------------------------ the picture's frame

func _build_layer() -> void:
	if is_instance_valid(_layer) and not _layer.is_queued_for_deletion():
		return
	_layer = CanvasLayer.new()
	_layer.layer = 0  # over the world, under the caption box
	add_child(_layer)
	_black = _rect(0.0, 360.0, Color(0, 0, 0, 0))
	_bars = [_rect(-30.0, 30.0, Color.BLACK), _rect(360.0, 30.0, Color.BLACK)]
	_hint = Label.new()
	_hint.text = "ENTER / A  next     ESC / START  skip"
	_hint.position = Vector2(8, 9)
	_hint.size = Vector2(624, 12)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.modulate = Color(0.62, 0.6, 0.74, 0.8)
	_hint.visible = false
	_layer.add_child(_hint)


func _rect(y: float, height: float, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = Vector2(0, y)
	r.size = Vector2(640, height)
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(r)
	return r


func _show_bars() -> void:
	if is_instance_valid(_layer) and _bars.size() and _bars[0].position.y < 0.0 and _black.color.a < 1.0:
		_layer.queue_free()  # still sliding away from the last time
	_build_layer()
	_hint.visible = true
	var t := create_tween().set_parallel()
	t.tween_property(_bars[0], ^"position:y", 0.0, 0.35)
	t.tween_property(_bars[1], ^"position:y", 330.0, 0.35)


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var c := Color(1.0, 0.85, 0.6)
	draw_line(Vector2(0, -100), Vector2(0, 8), c, 2.0)
	StageDraw.label(self, Vector2(4, -90), "%s (scene): %s" % [name, lines[0] if lines.size() else "(no lines)"], c)
