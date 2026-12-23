@tool
class_name ChiyoWalk
extends QuestGiver
## Chiyo, from the crossing to the bench outside the clinic. She recognises
## Sakura as the crew arrives, and that starts her quest. She walks beside the
## hero at her own pace, stops three times to talk, and waits at the bench.
## Everything that happens to her after that is in ChiyoMemory, BenchTicket and
## ChiyoGoodbye. No jokes in any of it.
##
## Put this node where she first stands. The stops are x positions in the stage.

const SHEET := &"centre_chiyo"
const BENCH_MARK := &"centre_chiyo_bench"
const CORD := &"centre_mem_cord"
const CALLED := &"centre_chiyo_called"
## How close the hero has to be for her to talk or keep walking.
const COMPANY := 300.0

@export var notice_range := 170.0
@export var speed := 78.0
@export var stops := PackedFloat32Array([2020, 2900, 3800])
@export var stop_marks: Array[StringName] = [&"centre_chiyo_stop_1", &"centre_chiyo_stop_2", &"centre_chiyo_stop_3"]
@export var first_stop := PackedStringArray()
@export var second_stop := PackedStringArray()
@export var third_stop := PackedStringArray()
## Where she sits down.
@export var bench_x := 4690.0

var npc: HubNpc

var _x := 0.0


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	npc = HubNpc.new()
	npc.sheet_id = SHEET
	npc.depth = 0.35
	npc.tint = Color(0.95, 0.9, 0.96)
	add_child(npc)
	_x = global_position.x
	for i in stops.size():
		if Party.has_mark(stop_marks[i]):
			_x = stops[i]
	if Party.has_mark(BENCH_MARK):
		_x = bench_x
	_build.call_deferred()


func _build() -> void:
	var level := owner as CinderWardLevel
	if level == null:
		return
	npc.build(level.get_node(^"Set3D/Ward"))
	npc.sprite.visible = not _gone_for_good()
	_place()


## She never has a prompt of her own: she talks when she wants to.
func usable() -> bool:
	return false


func _draw() -> void:
	if Engine.is_editor_hint():
		super()


## Sitting at the bench, and still there.
func at_bench() -> bool:
	return npc != null and npc.sprite != null and npc.sprite.visible and absf(_x - bench_x) < 4.0


func _gone_for_good() -> bool:
	return Party.has_mark(CALLED) or (Party.has_mark(BENCH_MARK) and Party.has_mark(CORD))


func _process(_delta: float) -> void:
	queue_redraw()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or npc == null or npc.sprite == null or not npc.sprite.visible:
		return
	var hero := get_tree().get_first_node_in_group(&"hero") as HeroController
	if hero == null:
		return
	var gap := hero.global_position.x - _x
	var here := absf(hero.global_position.y - global_position.y) < 400.0
	if not Party.quests_active.has(quest_id) and not Party.quests_done.has(quest_id):
		_play(&"idle", signi(int(gap)))
		if here and absf(gap) < notice_range and hero.is_on_floor():
			_begin()
		return
	if Party.has_mark(BENCH_MARK):
		_play(&"sit" if npc.sprite.sprite_frames.has_animation(&"sit") else &"idle", 1 if gap >= 0.0 else -1)
		# Once her cord is found she is called in, but never while anyone is looking.
		if _gone_for_good() and (not here or absf(gap) > 700.0):
			npc.sprite.visible = false
		return
	var next := _next_stop()
	var goal := stops[next] if next < stops.size() else bench_x
	if absf(_x - goal) < 2.0:
		if next < stops.size():
			_play(&"idle", 1 if gap >= 0.0 else -1)
			if here and absf(gap) < COMPANY and not StoryCaption.talking(get_tree()):
				Party.mark(stop_marks[next])
				StoryCaption.say(get_tree(), [first_stop, second_stop, third_stop][next])
		else:
			_play(&"idle", 1 if gap >= 0.0 else -1)
		return
	# She sets off when there is someone to walk with, and waits if they fall behind.
	if here and gap > -COMPANY and not (gap < -40.0 and StoryCaption.talking(get_tree())):
		_x = move_toward(_x, goal, speed * delta)
		_play(&"walk", 1 if goal > _x else -1)
	else:
		_play(&"idle", 1 if gap >= 0.0 else -1)
	_place()


func _begin() -> void:
	Party.mark(talk_mark)
	StoryCaption.hush(get_tree())
	StoryCaption.say(get_tree(), offer)
	Party.start_quest(quest_id)


func _next_stop() -> int:
	for i in stops.size():
		if not Party.has_mark(stop_marks[i]):
			return i
	return stops.size()


func _play(anim: StringName, dir: int) -> void:
	var spr := npc.sprite
	if spr.animation != anim or not spr.is_playing():
		spr.play(anim)
	if dir != 0 and spr.flip_h != (dir < 0):
		spr.flip_h = dir < 0
		var cell := spr.sprite_frames.get_frame_texture(anim, 0).get_width()
		spr.offset.x = -(cell + spr.offset.x)


func _place() -> void:
	npc.sprite.global_position.x = _x / HubNpc.PPM
