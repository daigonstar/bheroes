@tool
class_name HubNpc
extends Node2D
## Someone standing around in the hub. The sprite is drawn inside the 3D room
## at Depth metres behind the hero, so furniture in front covers it (the owner
## stands behind the counter) while its pixels stay the same size as the hero's.
##
## Art comes from assets/npcs/<sheet_id>/ (sheet.png + anims.json, the same
## format as heroes: tools/pack_hero_sheets.py makes both). Until that exists
## the first anims.json found in Stand-in is used, or else a plain silhouette.

@export var sheet_id: StringName = &""
@export var anim: StringName = &"idle":
	set(v):
		anim = v
		if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation(v):
			sprite.play(v)
## Things they do in turn while nobody's talking to them: rows of their sheet,
## or one of these. Empty: just Anim, for ever.
##   back 3               a row that plays once, then holds its end for 3 seconds
##   go 1396 right        walk to 1396 pixels from the left, and face right there
##   go Cat               walk up to somebody, who waits for them
##   home                 back to where you put them: end every trip with this
##   chat Lantern         a few words with somebody close by
@export var routine: PackedStringArray = []
## How many times each one plays before the next.
@export var routine_loops := 3
## Something they do once when you stop talking to them.
@export var after_talk: StringName = &""
## How far they stroll either way from where you put them, in pixels, whenever
## "walk" comes up in their Routine. 0: they stay put.
@export var walks := 0.0
@export var walk_speed := 22.0
## How far they go from where you put them, in pixels, when "walk" comes up in
## their Routine: minus is left. The next "walk" brings them home, so write it
## in pairs, with what they do there in between.
@export var strolls := 0.0
## Metres behind the play plane. 0 is level with the hero.
@export var depth := 0.6
## Lifts the feet off the floor (metres), for someone sitting on a stool.
@export var lift := 0.0
@export var flip := false
## Colour of the room's light on them.
@export var tint := Color(0.85, 0.78, 0.74)
## They only show from this point in the story on: a mission's id, a mark or a
## quest. Empty: always there.
@export var appears_after: StringName = &""
## An anims.json to borrow until this character has a sheet.
@export_file("*.json") var stand_in := ""
## Which of its animations to borrow. One that loops keeps moving; any other
## holds its last frame.
@export var stand_in_anim: StringName = &"victory"
## The row they use while they're speaking on their feet.
@export var talk_anim: StringName = &"talk"
## The row they use while they're speaking sitting down. Without one they go on
## with what they're doing.
@export var sit_talk_anim: StringName = &"talk_sit"
## The row they move with. Somebody who floats has no "walk".
@export var travel_anim: StringName = &"walk"

## Nobody strolls off while this is on: tests need to find people at home.
static var stay_home := false

const PPM := 40.0
const CAMERA_DISTANCE := 12.0
## A cutscene that sends them faster than this makes them run (pixels a second).
const RUNS_FROM := 120.0
## Rows drawn sitting down. Everything else is standing up.
const SEATED: Array[StringName] = [&"sit", &"polish", &"laugh", &"drink", &"eat", &"whittle", &"meditate", &"tea", &"talk_sit", &"listen_sit", &"laugh_sit"]
## How close somebody has to be for a chat, and how near they stop when they
## walk up to them (pixels).
const CHAT_REACH := 130.0
const CHAT_GAP := 34.0
## Nobody crosses more of the bunker than this after somebody.
const TOO_FAR := 320.0
## Who speaks when in a chat: true is the one who started it.
const CHAT_TURNS: Array[bool] = [true, false, true, false]
const CHAT_TURN := 2.2

## Not in the bunker today (HubVisit sets this).
var away := false:
	set(v):
		away = v
		_refresh()
## No After Talk for now (HubTalk sets this).
var quiet := false
var sprite: AnimatedSprite3D
var _borrowed := false
var _step := 0
var _loops := 0
var _talking := false
## What they were last doing when they weren't speaking: says if they're sitting.
var _doing: StringName = &""
## Which way they looked before you came to talk.
var _faced_left := false
## Where a "go" or "home" is taking them, or NAN.
var _goal := NAN
var _goal_face := 0
## Seconds left to hold the end of a row.
var _hold := 0.0
## Who's waiting for them, or chatting with them.
var _company: HubNpc
## Somebody has walked up to them, or is chatting with them: they stay put.
var _host: HubNpc
var _chat := -1.0
## No trips for now, just what they do on the spot (HubVisit sets this).
var stays_put := false
## Where they belong. Strolls start and end here.
var home_x := 0.0
## In a cutscene (HubScene sets this): no strolling off.
var busy := false:
	set(v):
		if busy == v:
			return
		busy = v
		if busy and _strolls():
			_settle()
var _out := false
var _on_the_way := false
## Counts the walks they've been sent on, so a new one ends the last.
var _errand := 0
var _heading := 1.0
var _anchor := Vector2.ZERO
var _cell := Vector2.ZERO


func _ready() -> void:
	queue_redraw()
	if Engine.is_editor_hint():
		return
	home_x = position.x
	_heading = -1.0 if flip else 1.0
	set_process(appears_after != &"" or _strolls())


## Whether they ever leave their spot by themselves.
func _strolls() -> bool:
	return walks > 0.0 or strolls != 0.0 or _has_errands()


func _has_errands() -> bool:
	for step in routine:
		if step.contains(" "):
			return true
	return false


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or sprite == null:
		return
	if appears_after != &"":
		_refresh()
	if _on_the_way:
		return
	if _hold > 0.0 and not _talking and _host == null:
		_hold -= delta
		if _hold <= 0.0:
			_next()
	elif _chat >= 0.0:
		_chat_on(delta)
	elif not is_nan(_goal):
		if not _talking and _host == null:
			_go_on(delta)
	elif _strolls() and not _talking and _host == null and sprite.animation == &"walk":
		if strolls != 0.0:
			_errand_step(delta)
		else:
			_stroll(delta)
	elif not _strolls():
		set_process(not sprite.visible)


## Walks to one end of the beat, then turns round and does the next thing.
func _stroll(delta: float) -> void:
	SpriteSheet.keep_step(sprite, walk_speed)
	position.x += _heading * walk_speed * delta
	if (position.x - home_x) * _heading >= walks:
		position.x = home_x + walks * _heading
		_heading = -_heading
		_next()
	else:
		_face(_heading < 0.0)
	sprite.global_position.x = global_position.x / PPM


## Out to the other end of their stroll, or home again.
func _errand_step(delta: float) -> void:
	var goal := home_x if _out else home_x + strolls
	SpriteSheet.keep_step(sprite, walk_speed)
	if position.x != goal:
		_face(goal < position.x)
	position.x = move_toward(position.x, goal, walk_speed * delta)
	sprite.global_position.x = global_position.x / PPM
	if position.x == goal:
		_out = not _out
		if not _out:
			_face(flip)
		_next()


## One step nearer to where "go" or "home" is taking them.
func _go_on(delta: float) -> void:
	if _company:
		if not _company.free_for(self) or absf(_company.position.x - position.x) > TOO_FAR:
			_give_up()
			return
		if absf(_company.position.x - position.x) < CHAT_REACH:
			_company.wait_for(self)
		_goal = _company.position.x + (CHAT_GAP if position.x > _company.position.x else -CHAT_GAP)
	SpriteSheet.keep_step(sprite, walk_speed)
	if not is_equal_approx(position.x, _goal):
		_face(_goal < position.x)
	position.x = move_toward(position.x, _goal, walk_speed * delta)
	sprite.global_position.x = global_position.x / PPM
	if not is_equal_approx(position.x, _goal):
		return
	position.x = _goal
	_goal = NAN
	if _company:
		_face(_company.position.x < position.x)
	elif _goal_face != 0:
		_face(_goal_face < 0)
	_next()


## The one they were walking up to has gone off somewhere: home again, and on
## with whatever comes after that.
func _give_up() -> void:
	_part()
	_goal = NAN
	_skip_outing()
	if position.x != home_x:
		_step = posmod(_step - 1, routine.size())  # the "home" itself
	_carry_on.call_deferred()


## Whether somebody can walk up to them or start a chat.
func free_for(who: HubNpc) -> bool:
	return here() and sprite != null and not busy and not _talking and not _on_the_way \
			and (_host == null or _host == who) and is_nan(_goal) and _company == null


## Stops for somebody who's on the way over.
func wait_for(who: HubNpc) -> void:
	if _host == who:
		return
	_host = who
	_play(_rest_row())


## Shuffles along on the seat to make room, or back again. That's home now.
func scoot(x: float) -> void:
	var there := position.x == home_x
	home_x = x
	if there and sprite and is_inside_tree():
		var t := create_tween()
		t.tween_method(func(at: float) -> void:
			position.x = at
			sprite.global_position.x = global_position.x / PPM, position.x, x, 0.35)


## Something else to do from now on, starting at the top.
func new_routine(steps: PackedStringArray) -> void:
	_part()
	_goal = NAN
	routine = steps
	_step = 0
	if sprite:
		_carry_on()


## They can get on with their own things again.
func let_go() -> void:
	_host = null
	if sprite and not _talking:
		if position.x == home_x:
			_face(flip)
		_carry_on()


## Says goodbye to whoever they were with.
func _part() -> void:
	_chat = -1.0
	if _company:
		var was := _company
		_company = null
		if was._host == self:
			was.let_go()


func _start_chat(with: String) -> void:
	var who := get_parent().get_node_or_null(with) as HubNpc
	if who == _company and who != null:
		_company = null  # walked over to them already
	if who == null or busy or stay_home or not who.free_for(self) or absf(who.position.x - position.x) > CHAT_REACH:
		_next.call_deferred()
		return
	_company = who
	who.wait_for(self)
	_face(who.position.x < position.x)
	who._face(position.x < who.position.x)
	_chat = 0.0
	_chat_turn(0)


func _chat_on(delta: float) -> void:
	if _talking or _company == null or _company._talking or busy or not _company.here():
		_end_chat()
		return
	var before := int(_chat / CHAT_TURN)
	_chat += delta
	var turn := int(_chat / CHAT_TURN)
	if turn >= CHAT_TURNS.size():
		_end_chat()
	elif turn != before:
		_chat_turn(turn)


func _chat_turn(turn: int) -> void:
	var mine := CHAT_TURNS[turn]
	_play(_talk_row() if mine else _rest_row())
	_company._play(_company._rest_row() if mine else _company._talk_row())


func _end_chat() -> void:
	_part()
	if not _talking:
		if position.x == home_x:
			_face(flip)
		_next()


## Their way of speaking, standing or sitting, whichever they're doing now.
func _talk_row() -> StringName:
	var row := sit_talk_anim if sitting() else talk_anim
	return row if sprite.sprite_frames.has_animation(row) else _rest_row()


## Something quiet to do while somebody else speaks.
func _rest_row() -> StringName:
	var row: StringName = &"sit" if sitting() else &"idle"
	if sitting() and sprite.sprite_frames.has_animation(_doing) and sprite.sprite_frames.get_animation_loop(_doing):
		return _doing
	return row if sprite.sprite_frames.has_animation(row) else _doing


func sitting() -> bool:
	return SEATED.has(_doing)


func _play(row: StringName) -> void:
	sprite.speed_scale = 1.0
	if sprite.sprite_frames.has_animation(row):
		sprite.play(row)


## A cutscene is starting: whoever's out walks home, and stays there.
func _settle() -> void:
	_part()
	_goal = NAN
	_hold = 0.0
	if _has_errands():
		_step = 0
		if sprite:
			_carry_on()
			if position.x != home_x and not _on_screen(position.x):
				place(home_x)  # too far off for anybody to see them walk
			elif position.x != home_x:
				await walk_to(home_x, walk_speed * 2.0, func() -> bool: return not busy)
				if position.x == home_x:
					_face(flip)
		return
	var walking := routine[_step] == "walk"
	if _out and walking:  # already on the way home
		_step = (_step + 1) % routine.size()
	elif _out or walking:
		_skip_outing()
	if sprite:
		_carry_on()
	_out = false
	if sprite and position.x != home_x:
		await walk_to(home_x, walk_speed * 2.0, func() -> bool: return not busy)
		if position.x == home_x:
			_face(flip)


func _on_screen(x: float) -> bool:
	var camera := get_viewport().get_camera_2d()
	return camera == null or absf(camera.get_screen_center_position().x - x) < 360.0


func _face(left: bool) -> void:
	sprite.flip_h = left
	var x := _cell.x - _anchor.x if left else _anchor.x
	sprite.offset = Vector2(-x, _anchor.y - _cell.y)


## Called by the hub with its Set3D node.
func build(set_3d: Node3D) -> void:
	sprite = AnimatedSprite3D.new()
	sprite.name = String(name)
	sprite.centered = false
	sprite.shaded = false
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.pixel_size = (CAMERA_DISTANCE + depth) / CAMERA_DISTANCE / PPM
	sprite.modulate = tint
	var anchor := Vector2.ZERO
	var cell := Vector2.ZERO
	var path := "res://assets/npcs/%s/anims.json" % sheet_id
	if not FileAccess.file_exists(path):
		path = stand_in
		_borrowed = true
	if path != "" and FileAccess.file_exists(path):
		var sheet := SpriteSheet.load_sheet(path)
		sprite.sprite_frames = sheet.frames
		sprite.texture_filter = sheet.filter_3d()
		if not _borrowed and FileAccess.file_exists(stand_in):
			# Only the hero's own sheet has a run, for when a scene hurries them.
			var extra: Array[StringName] = [&"run", travel_anim]
			for step in routine:
				extra.append(StringName(step.get_slice(" ", 0)))
			sheet.fill_from(SpriteSheet.load_sheet(stand_in), extra)
		anchor = sheet.anchor
		cell = Vector2(sheet.cell_size)
	else:
		sprite.sprite_frames = _silhouette()
		cell = Vector2(40, 76)
		anchor = Vector2(20, 76)
	_anchor = anchor
	_cell = cell
	_face(flip)
	sprite.process_mode = Node.PROCESS_MODE_ALWAYS  # keeps moving while a talk box pauses the game
	set_3d.add_child(sprite)
	sprite.global_position = Vector3(global_position.x / PPM, -global_position.y / PPM + lift, -depth)
	if not sprite.sprite_frames.has_animation(stand_in_anim):
		_borrowed = false
	sprite.animation_looped.connect(_on_looped)
	if _strolls():
		set_process(true)
	sprite.animation_finished.connect(_on_finished)
	_carry_on()
	_refresh()


func _on_looped() -> void:
	_loops += 1
	var strolling := _strolls() and sprite.animation == &"walk"
	if routine.is_empty() or _talking or _on_the_way or strolling or _loops < routine_loops:
		return
	if _host or _chat >= 0.0 or not is_nan(_goal):
		return
	_next()


## A row that plays once is over: on to the next thing, or back to work.
func _on_finished() -> void:
	if _host or _chat >= 0.0 or _hold > 0.0:
		return
	if not routine.is_empty() and not _talking and sprite.animation == StringName(routine[_step].get_slice(" ", 0)):
		_hold = routine[_step].get_slice(" ", 1).to_float() if routine[_step].contains(" ") else 0.0
		if _hold <= 0.0:
			_next()
	else:
		_carry_on()


func _next() -> void:
	if routine.is_empty():
		_carry_on()
		return
	_step = (_step + 1) % routine.size()
	if routine[_step].begins_with("go ") and (busy or stay_home or stays_put):
		_skip_outing()
	if routine[_step] == "walk" and walks <= 0.0 and (strolls == 0.0 or busy or stay_home):
		_skip_outing()
	_carry_on()


## Past everything they'd do while they're out, to the first thing back home.
func _skip_outing() -> void:
	for i in routine.size():
		_step = (_step + 1) % routine.size()
		if routine[_step] == "walk" or routine[_step] == "home":
			break
	_step = (_step + 1) % routine.size()


## Back to what they were doing.
func _carry_on() -> void:
	_loops = 0
	_hold = 0.0
	sprite.speed_scale = 1.0
	if _talking:
		_play(_talk_row())
		return
	if _host:
		_play(_rest_row())
		return
	var next := StringName(routine[_step]) if not routine.is_empty() else anim
	if busy and position.x != home_x and not _on_the_way:
		next = &"idle"  # no sitting down in the middle of the room
	elif not routine.is_empty() and _errand_starts(routine[_step]):
		return
	elif not routine.is_empty():
		next = StringName(routine[_step].get_slice(" ", 0))
	if _borrowed and (routine.is_empty() or not sprite.sprite_frames.has_animation(next)):
		next = stand_in_anim
	if not sprite.sprite_frames.has_animation(next):
		next = StringName(sprite.sprite_frames.get_animation_names()[0])
	_doing = next
	if _borrowed and next == stand_in_anim and not sprite.sprite_frames.get_animation_loop(next):
		sprite.stop()
		sprite.animation = next
		sprite.frame = sprite.sprite_frames.get_frame_count(next) - 1
	else:
		sprite.play(next)


## Starts a "go", "home" or "chat". False if it's just a row of their sheet.
func _errand_starts(step: String) -> bool:
	var words := step.split(" ", false)
	if words[0] == "chat":
		_start_chat(words[1])
		return true
	if words[0] != "go" and words[0] != "home":
		return false
	if not is_nan(_goal):  # somebody stopped them on the way
		_play(travel_anim)
		return true
	_part()
	_goal_face = 0
	if words[0] == "home":
		_goal = home_x
		_goal_face = -1 if flip else 1
	elif words[1].is_valid_float():
		_goal = words[1].to_float()
		if words.size() > 2:
			_goal_face = -1 if words[2] == "left" else 1
	else:
		_company = get_parent().get_node_or_null(words[1]) as HubNpc
		if _company == null or not _company.free_for(self) or absf(_company.position.x - position.x) > TOO_FAR:
			_company = null
			_give_up()
			return true
		_goal = _company.position.x
	_doing = &"idle"
	_play(travel_anim)
	set_process(true)
	return true


## Does one thing once (a row that doesn't loop), then carries on.
func act(what: StringName) -> void:
	if sprite and sprite.sprite_frames.has_animation(what):
		_loops = 0
		_hold = 0.0
		_doing = what
		sprite.stop()
		sprite.speed_scale = 1.0
		sprite.play(what)


## They turn to you and speak while it's on, standing or sitting as they are. Someone
## who strolls and can't talk (the cat) sits down to listen.
func talk(on: bool, to := NAN) -> void:
	if sprite == null:
		return
	var seated := sitting()
	if sprite.sprite_frames.has_animation(talk_anim) or sprite.sprite_frames.has_animation(sit_talk_anim):
		if on:
			_end_company()
			_faced_left = sprite.flip_h
			if not is_nan(to) and absf(to - position.x) > 6.0:
				_face(to < position.x)
		elif _talking:
			_face(_faced_left)
		_talking = on
		if not on and not quiet and sprite.sprite_frames.has_animation(after_talk) and SEATED.has(after_talk) == seated \
				and is_nan(_goal):
			act(after_talk)
		else:
			_carry_on()
	elif walks > 0.0 and sprite.sprite_frames.has_animation(&"sit"):
		_talking = on
		act(&"sit" if on or after_talk == &"" else after_talk)


## You've come to talk, so their chat is over, for both of them.
func _end_company() -> void:
	if _chat >= 0.0:
		_part()
		if position.x == home_x:
			_face(flip)
		_step = (_step + 1) % routine.size()
	elif _host and _host._chat >= 0.0:
		_host._end_chat()


## In a cutscene: moves their mouth while the line is theirs.
func speak(on: bool) -> void:
	if sprite and on != _talking:
		var loops := sprite.sprite_frames.has_animation(_doing) and sprite.sprite_frames.get_animation_loop(_doing)
		var carry_on := not on and busy and loops and _doing != travel_anim and _doing != &"run"
		_talking = on
		if carry_on:
			_play(_doing)
		else:
			_carry_on()


## While you're talking to them: they close their mouth while you speak.
func listen(on: bool) -> void:
	if sprite and _talking and sprite.sprite_frames.has_animation(talk_anim):
		_play(_rest_row() if on else _talk_row())


## In a cutscene: turns to look left or right.
func look(left: bool) -> void:
	if sprite:
		_face(left)


## In a cutscene: crosses the room to x, in pixels from the left, and stops
## there. Stop is asked on the way whether to give up. Fast ones run, if they can.
## People whose sheet has no steps in it stay where they are.
func walk_to(x: float, speed: float, stop: Callable) -> void:
	var steps: Array[StringName] = [travel_anim, &"run"]
	if speed > RUNS_FROM:
		steps.reverse()
	var step := steps[0] if sprite.sprite_frames.has_animation(steps[0]) else steps[1]
	if not sprite.sprite_frames.has_animation(step):
		return
	_errand += 1
	var errand := _errand
	_part()
	_goal = NAN
	_hold = 0.0
	_doing = &"idle"
	_on_the_way = true
	_face(x < position.x)
	sprite.play(step)
	SpriteSheet.keep_step(sprite, speed)
	while is_inside_tree() and not stop.call() and not is_equal_approx(position.x, x):
		position.x = move_toward(position.x, x, speed * get_process_delta_time())
		sprite.global_position.x = global_position.x / PPM
		await get_tree().process_frame
		if errand != _errand:
			return
	_on_the_way = false
	sprite.speed_scale = 1.0
	_carry_on()


## Puts them somewhere at once, facing the way they usually do there. That's
## home from now on.
func place(x: float) -> void:
	_errand += 1
	_part()
	_goal = NAN
	_hold = 0.0
	_on_the_way = false
	_out = false
	position.x = x
	home_x = x
	if sprite:
		sprite.pixel_size = (CAMERA_DISTANCE + depth) / CAMERA_DISTANCE / PPM
		sprite.global_position = Vector3(global_position.x / PPM, -global_position.y / PPM + lift, -depth)
		_face(flip)


func _refresh() -> void:
	if sprite:
		sprite.visible = here()


## Whether they're in the bunker at all just now.
func here() -> bool:
	return not away and Party.happened(appears_after)


## A dark person-shaped cut-out: clearly unfinished, but the right height.
func _silhouette() -> SpriteFrames:
	var img := Image.create(40, 76, false, Image.FORMAT_RGBA8)
	for y in 76:
		var half := 0.0
		if y >= 4 and y < 17:
			half = sqrt(maxf(0.0, 42.0 - pow(y - 10.5, 2)))
		elif y >= 17 and y < 21:
			half = 3.0
		elif y >= 21 and y < 48:
			half = 10.0 - (y - 21) * 0.08
		elif y >= 48:
			half = 9.0
		for x in 40:
			var dx := absf(x - 19.5)
			if dx > half or (y > 52 and dx < 1.5):
				continue
			var edge := dx > half - 1.5
			img.set_pixel(x, y, Color(0.62, 0.48, 0.46) if edge else Color(0.3, 0.24, 0.29))
	var frames := SpriteFrames.new()
	frames.add_frame(&"default", ImageTexture.create_from_image(img))
	return frames


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var c := Color(0.6, 0.9, 1.0)
	draw_rect(Rect2(-10, -72 - lift * PPM, 20, 72), Color(c, 0.35))
	StageDraw.label(self, Vector2(-14, -76 - lift * PPM), name, c)
