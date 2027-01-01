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
##   go upstairs 1540     the same, on the other floor ("downstairs" too)
##   go Cat               walk up to somebody, who waits for them
##   go Sofa              sit down on a free seat: a station whose Action is Sit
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
## Metres behind the play plane. 0 is level with the hero.
@export var depth := 0.6:
	set(v):
		depth = v
		_back = v
## Lifts the feet off the floor (metres), for someone sitting on a stool.
@export var lift := 0.0:
	set(v):
		lift = v
		_raised = v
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
const CHAT_REACH := 150.0
const CHAT_GAP := 34.0
## Nobody goes further than this after somebody (on either floor).
const TOO_FAR := 320.0
## Who speaks when in a chat: true is the one who started it.
const CHAT_TURNS: Array[bool] = [true, false, true, false]
const CHAT_TURN := 2.2
## Metres per second when stepping back to a seat, or forward from it.
const STEP_BACK := 1.5

## Not in the bunker today (HubVisit sets this).
var away := false:
	set(v):
		away = v
		_refresh()
## No After Talk for now (HubTalk sets this).
var quiet := false
var sprite: AnimatedSprite3D
var _borrowed := false
## How big they are beside a full-size person (their sheet says).
var _size := 1.0
## How far back and how high up they are now: Depth and Lift, or a seat's.
var _back := 0.6
var _raised := 0.0
var _step := 0
var _loops := 0
var _talking := false
## What they were last doing when they weren't speaking: says if they're sitting.
var _doing: StringName = &""
## Which way they looked before you came to talk.
var _faced_left := false
## Where a "go" or "home" is taking them, while it does.
var _going := false
var _goal := Vector2.ZERO
var _goal_face := 0
## Seconds left to hold the end of a row.
var _hold := 0.0
## The seat they're on, or on the way to.
var _seat: HubStation
## The stairs, on a trip that uses them.
var _stairs: HubStairwell
## Who's waiting for them, or chatting with them.
var _company: HubNpc
## Somebody has walked up to them, or is chatting with them: they stay put.
var _host: HubNpc
var _chat := -1.0
## No trips for now, just what they do on the spot (HubVisit sets this).
var stays_put := false
## Where they belong. Strolls start and end here.
var home := Vector2.ZERO
var home_x: float:
	get:
		return home.x
	set(v):
		home.x = v
## In a cutscene (HubScene sets this): no strolling off.
var busy := false:
	set(v):
		if busy == v:
			return
		busy = v
		if busy and _strolls():
			_settle()
## In a cutscene away from their own furniture: stand instead of sitting or working.
var standing := false:
	set(v):
		if standing == v:
			return
		standing = v
		if sprite and not _on_the_way:
			_carry_on()
var _on_the_way := false
## Counts the walks they've been sent on, so a new one ends the last.
var _errand := 0
var _heading := 1.0
var _anchor := Vector2.ZERO
var _cell := Vector2.ZERO
## Rows borrowed from their fighting sheet, which has bigger cells.
var _other: SpriteSheet
var _other_rows: Array[StringName] = []


func _ready() -> void:
	queue_redraw()
	if Engine.is_editor_hint():
		return
	home = position
	_heading = -1.0 if flip else 1.0
	set_process(appears_after != &"" or _strolls())


## Whether they ever leave their spot by themselves.
func _strolls() -> bool:
	return walks > 0.0 or _has_errands()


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
	elif _going:
		if not _talking and _host == null:
			_go_on(delta)
	elif _strolls() and not _talking and _host == null and sprite.animation == &"walk":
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
	_sync_sprite()


## Puts the picture where they are. Further back is smaller, and up the stairs.
func _sync_sprite() -> void:
	if sprite == null or not is_inside_tree():
		return
	var back := _stairs.depth_at(position, _back) if _stairs else _back
	sprite.pixel_size = (CAMERA_DISTANCE + back) / CAMERA_DISTANCE / PPM * _size
	sprite.global_position = Vector3(global_position.x / PPM, -global_position.y / PPM + _raised, -back)


## One step nearer to a place on either floor. True once they're there.
func _step_towards(to: Vector2, distance: float, back: float, delta: float) -> bool:
	var hub := owner as SafehouseHub
	var way: Array[Vector2] = [to]
	if hub:
		way = hub.route_between(position, to)
	if way.size() > 1 and hub:
		_stairs = hub.get_node_or_null(^"Stairwell") as HubStairwell
	while way.size() > 1 and position.is_equal_approx(way[0]):
		way.pop_front()
	if not is_equal_approx(way[0].x, position.x):
		_face(way[0].x < position.x)
	position = position.move_toward(way[0], distance)
	_back = move_toward(_back, back, STEP_BACK * delta)
	var there := way.size() == 1 and position.is_equal_approx(to)
	if there:
		position = to
		_back = back
		_stairs = null
	_sync_sprite()
	return there


## One step nearer to where "go" or "home" is taking them.
func _go_on(delta: float) -> void:
	if _company:
		if not _company.free_for(self) or absf(_company.position.x - position.x) > _reach(_company):
			_give_up()
			return
		if _near(_company):
			_company.wait_for(self)
		_goal = _company.position + Vector2(CHAT_GAP if position.x > _company.position.x else -CHAT_GAP, 0)
	elif _seat and not _seat.free_for(self):
		_give_up()
		return
	SpriteSheet.keep_step(sprite, walk_speed)
	if not _step_towards(_goal, walk_speed * delta, _seat.seat_depth if _seat else depth, delta):
		return
	_going = false
	_raised = _seat.seat_lift if _seat else lift
	_sync_sprite()
	if _company:
		_face(_company.position.x < position.x)
	elif _goal_face != 0:
		_face(_goal_face < 0)
	_next()


## Close enough for a few words.
func _near(who: HubNpc) -> bool:
	return is_equal_approx(who.position.y, position.y) and absf(who.position.x - position.x) < CHAT_REACH


## How far along the bunker they'd go after somebody. On the way to the stairs
## they can be further off than when they set out.
func _reach(who: HubNpc) -> float:
	return TOO_FAR if is_equal_approx(who.position.y, position.y) else TOO_FAR * 2.0


## The one they were walking up to has gone off somewhere: home again, and on
## with whatever comes after that.
func _give_up() -> void:
	_part()
	_going = false
	_seat = null
	_skip_outing()
	if position != home:
		_step = posmod(_step - 1, routine.size())  # the "home" itself
	_carry_on.call_deferred()


## Whether somebody can walk up to them or start a chat.
func free_for(who: HubNpc) -> bool:
	return here() and sprite != null and not busy and not _talking and not _on_the_way \
			and (_host == null or _host == who) and not _going and _company == null


## Stops for somebody who's on the way over.
func wait_for(who: HubNpc) -> void:
	if _host == who:
		return
	_host = who
	_play(_rest_row())


## Something else to do from now on, starting at the top.
func new_routine(steps: PackedStringArray) -> void:
	_part()
	_going = false
	routine = steps
	_step = 0
	if sprite:
		_carry_on()


## They can get on with their own things again.
func let_go() -> void:
	_host = null
	if sprite and not _talking:
		if position == home:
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
	if who == null or busy or stay_home or not who.free_for(self) or not _near(who):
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
		if position == home:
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


func sits_on(seat: HubStation) -> bool:
	return _seat == seat and not _going and here()


func _play(row: StringName) -> void:
	sprite.speed_scale = 1.0
	if sprite.sprite_frames.has_animation(row):
		sprite.play(row)


## A cutscene is starting: whoever's out walks home, and stays there.
func _settle() -> void:
	_part()
	_going = false
	_hold = 0.0
	_step = 0
	if sprite == null:
		return
	_carry_on()
	if position.distance_to(home) < 1.0 or not _on_screen(position):
		place(home.x, home.y)  # there already, or too far off for anybody to see them walk
		_carry_on()
	else:
		await walk_to_point(home, walk_speed * 2.0, func() -> bool: return not busy)
		if position == home:
			_face(flip)


func _on_screen(p: Vector2) -> bool:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return true
	var off := (camera.get_screen_center_position() - p).abs()
	return off.x < 360.0 and off.y < 260.0


func _face(left: bool) -> void:
	sprite.flip_h = left
	var ours := not _other_rows.has(sprite.animation)
	var anchor := _anchor if ours else _other.anchor
	var cell := _cell if ours else Vector2(_other.cell_size)
	var x := cell.x - anchor.x if left else anchor.x
	sprite.offset = Vector2(-x, anchor.y - cell.y)


## Called by the hub with its Set3D node.
func build(set_3d: Node3D) -> void:
	sprite = AnimatedSprite3D.new()
	sprite.name = String(name)
	sprite.centered = false
	sprite.shaded = false
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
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
		_size = sheet.scale
		if not _borrowed and FileAccess.file_exists(stand_in):
			# Only the hero's own sheet has a run, for when a scene hurries them.
			var extra: Array[StringName] = [&"run", travel_anim]
			for step in routine:
				extra.append(StringName(step.get_slice(" ", 0)))
			_other = SpriteSheet.load_sheet(stand_in)
			for row in extra:
				if not sheet.frames.has_animation(row):
					_other_rows.append(row)
			sheet.fill_from(_other, extra, false)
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
	_sync_sprite()
	if not sprite.sprite_frames.has_animation(stand_in_anim):
		_borrowed = false
	sprite.animation_looped.connect(_on_looped)
	if _strolls():
		set_process(true)
	sprite.animation_finished.connect(_on_finished)
	sprite.animation_changed.connect(func() -> void: _face(sprite.flip_h))
	_carry_on()
	_refresh()


func _on_looped() -> void:
	_loops += 1
	var strolling := _strolls() and sprite.animation == &"walk"
	if routine.is_empty() or _talking or _on_the_way or standing or strolling or _loops < routine_loops:
		return
	if _host or _chat >= 0.0 or _going:
		return
	_next()


## A row that plays once is over: on to the next thing, or back to work.
func _on_finished() -> void:
	if _host or _chat >= 0.0 or _hold > 0.0 or _going:
		return
	if not routine.is_empty() and not _talking and not standing and sprite.animation == StringName(routine[_step].get_slice(" ", 0)):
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
	_carry_on()


## Past everything they'd do while they're out, to the first thing back home.
func _skip_outing() -> void:
	for i in routine.size():
		_step = (_step + 1) % routine.size()
		if routine[_step] == "home":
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
	if standing or busy and position != home and not _on_the_way:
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
	if position == home and not _on_the_way and _raised != lift:
		_raised = lift
		_sync_sprite()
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
	if _going:  # somebody stopped them on the way
		_play(travel_anim)
		return true
	_part()
	_seat = null
	_goal_face = 0
	if words[0] == "home":
		_goal = home
		_goal_face = -1 if flip else 1
	else:
		words.remove_at(0)
		var to_floor := home.y
		if words[0] == "upstairs" or words[0] == "downstairs":
			to_floor = (owner as SafehouseHub).stairs_top.y if words[0] == "upstairs" else 0.0
			words.remove_at(0)
		if words[0].is_valid_float():
			_goal = Vector2(words[0].to_float(), to_floor)
			if words.size() > 1:
				_goal_face = -1 if words[1] == "left" else 1
		elif not _go_to(words[0]):
			_give_up()
			return true
	_going = true
	_raised = 0.0
	_doing = &"idle"
	_play(travel_anim)
	set_process(true)
	return true


## Sets off for somebody, or for a seat. False if they're busy, or it's taken.
func _go_to(who_or_seat: String) -> bool:
	_company = get_parent().get_node_or_null(who_or_seat) as HubNpc
	if _company:
		if not _company.free_for(self) or absf(_company.position.x - position.x) > TOO_FAR:
			_company = null
			return false
		_goal = _company.position
		return true
	_seat = owner.get_node_or_null("Stations/" + who_or_seat) as HubStation if owner else null
	if _seat == null or not _seat.free_for(self):
		_seat = null
		return false
	_goal = _seat.position
	_goal_face = -1 if _seat.seat_faces_left else 1
	return true


## Does one thing once (a row that doesn't loop), then carries on.
func act(what: StringName) -> void:
	if sprite and sprite.sprite_frames.has_animation(what):
		_loops = 0
		_hold = 0.0
		if sitting() and not SEATED.has(what):
			_raised = 0.0  # off the stool
			_sync_sprite()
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
				and not _going and not standing:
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
		if position == home:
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


## In a cutscene: crosses the room to x on the floor they're on, and stops there.
func walk_to(x: float, speed: float, stop: Callable) -> void:
	await walk_to_point(Vector2(x, position.y), speed, stop)


## Walks to a place on either floor, by the stairs if need be. Stop is asked on
## the way whether to give up. Fast ones run, if they can. People whose sheet has
## no steps in it stay where they are.
func walk_to_point(target: Vector2, speed: float, stop: Callable) -> void:
	var steps: Array[StringName] = [travel_anim, &"run"]
	if speed > RUNS_FROM:
		steps.reverse()
	var step := steps[0] if sprite.sprite_frames.has_animation(steps[0]) else steps[1]
	if not sprite.sprite_frames.has_animation(step):
		return
	_errand += 1
	var errand := _errand
	_part()
	_going = false
	_seat = null
	_hold = 0.0
	_doing = &"idle"
	_on_the_way = true
	_raised = 0.0
	sprite.play(step)
	SpriteSheet.keep_step(sprite, speed)
	while is_inside_tree() and not stop.call():
		var delta := get_process_delta_time()
		if _step_towards(target, speed * delta, depth, delta):
			break
		await get_tree().process_frame
		if errand != _errand:
			return
	_on_the_way = false
	if position == home:
		_raised = lift
		_sync_sprite()
	sprite.speed_scale = 1.0
	_carry_on()


## Puts them somewhere at once, facing the way they usually do there. That's
## home from now on. Omit y to keep them on the floor they're on.
func place(x: float, y := NAN) -> void:
	_errand += 1
	_part()
	_going = false
	_seat = null
	_stairs = null
	_hold = 0.0
	_on_the_way = false
	position = Vector2(x, position.y if is_nan(y) else y)
	home = position
	_back = depth
	_raised = lift
	if sprite:
		_sync_sprite()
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
