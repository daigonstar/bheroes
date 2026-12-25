@tool
class_name ChiyoWalk
extends QuestGiver
## Chiyo herself, wherever she is standing or sitting in the street: on the
## crossing until the crew meets her, then on the bench outside the clinic. The
## meeting and the walk between the two are a cutscene (ChiyoMeeting).
## Everything that happens to her after that is in ChiyoMemory, BenchTicket and
## ChiyoGoodbye. No jokes in any of it.
##
## Put this node where she first stands.

const SHEET := &"centre_chiyo"
const WALKED := &"centre_chiyo_walked"
const BENCH_MARK := &"centre_chiyo_bench"
const CORD := &"centre_mem_cord"
const CALLED := &"centre_chiyo_called"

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
	_build.call_deferred()


func _build() -> void:
	var level := owner as CinderWardLevel
	if level == null:
		return
	npc.build(level.get_node(^"Set3D/Ward"))
	npc.sprite.visible = not _gone_for_good()
	_place()


## She never has a prompt of her own: the crew meets her in a cutscene.
func usable() -> bool:
	return false


func _draw() -> void:
	if Engine.is_editor_hint():
		super()


## Sitting at the bench, and still there.
func at_bench() -> bool:
	return npc != null and npc.sprite != null and npc.sprite.visible and absf(_x - bench_x) < 4.0


## While the cutscene has her on stage, she isn't in the street as well.
func on_stage(on: bool) -> void:
	if npc and npc.sprite:
		npc.sprite.visible = not on and not _gone_for_good()
		_place()


func _gone_for_good() -> bool:
	return Party.has_mark(CALLED) or (Party.has_mark(BENCH_MARK) and Party.has_mark(CORD))


func _process(_delta: float) -> void:
	queue_redraw()


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or npc == null or npc.sprite == null or not npc.sprite.visible:
		return
	var hero := get_tree().get_first_node_in_group(&"hero") as HeroController
	if hero == null:
		return
	_place()
	var gap := hero.global_position.x - _x
	var sits := at_bench() and npc.sprite.sprite_frames.has_animation(&"sit")
	_play(&"sit" if sits else &"idle", 1 if gap >= 0.0 else -1)
	# Once her cord is found she is called in, but never while anyone is looking.
	var here := absf(hero.global_position.y - global_position.y) < 400.0
	if _gone_for_good() and (not here or absf(gap) > 700.0):
		npc.sprite.visible = false


func _play(anim: StringName, dir: int) -> void:
	var spr := npc.sprite
	if spr.animation != anim or not spr.is_playing():
		spr.play(anim)
	if dir != 0 and spr.flip_h != (dir < 0):
		spr.flip_h = dir < 0
		var cell := spr.sprite_frames.get_frame_texture(anim, 0).get_width()
		spr.offset.x = -(cell + spr.offset.x)


func _place() -> void:
	_x = bench_x if Party.has_mark(WALKED) or Party.has_mark(BENCH_MARK) else global_position.x
	npc.sprite.global_position.x = _x / HubNpc.PPM
