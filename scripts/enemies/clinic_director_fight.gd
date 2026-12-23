class_name ClinicDirectorFight
extends StageBoss
## The fight in Ward Zero (Chapter 4c, "The cure"). Director Shirane's Aegis is
## fed by three lines over the cradles. Cut all three and she staggers; after a
## while her orderlies hook them up again. At half health she hooks herself to
## the line: two orderlies come in, and strikes start coming down from the
## ceiling where a violet thread shows first. If the party falls it all starts
## over. The patients in the cradles can't be hit.

const DIRECTOR_SCENE := preload("res://scenes/enemies/clinic_director.tscn")
const ORDERLY_SCENE := preload("res://scenes/enemies/trooper.tscn")
const VIOLET := Color(0.72, 0.42, 1.0)
const AIM_TIME := 0.95

## Where the three couplings hang, from the arena's left edge, and how high.
@export var coupling_xs := PackedFloat32Array([210, 450, 690])
@export var coupling_height := 92.0
@export var ceiling_height := 320.0
## Seconds before cut lines are hooked up again, in each half of the fight.
@export var reconnect_time := 13.0
@export var reconnect_time_2 := 10.0
@export var strike_interval := 2.8

var director: ClinicDirector
var couplings: Array[LineCoupling] = []

var _orderlies: Array[Enemy] = []
var _reconnect := 0.0
var _strike_clock := 0.0
var _strikes: Array[float] = []  # where this round's strikes land
var _hinted := false
var _take := 0


func _begin_fight() -> void:
	_take += 1
	_hinted = false
	director = DIRECTOR_SCENE.instantiate() as ClinicDirector
	director.position = Vector2(arena_right - 190.0, floor_y)
	director.facing = -1
	director.ceiling_height = ceiling_height
	get_parent().add_child(director)
	director.hooked_up.connect(_on_hooked_up)
	director.defeated.connect(_on_director_defeated)
	for x in coupling_xs:
		var c := LineCoupling.new()
		c.position = Vector2(arena_left + x, floor_y - coupling_height)
		c.line_length = ceiling_height - coupling_height
		c.cut.connect(_on_cut)
		get_parent().add_child(c)
		couplings.append(c)
	director.set_fed(true)
	bar.show_boss("DIRECTOR SHIRANE", "Cure Clinic", director.max_hp, director.max_hp)
	bar.track(director)
	StoryCaption.say(get_tree(), [
		"SHIRANE: You are in a recovery ward. Lower your voices.",
		"RENJI: Leave the cradles alone. It's the lines over them that feed her.",
		"SAKURA: Three of them. Cut them all.",
	])


func whole_lines() -> int:
	return couplings.filter(func(c: LineCoupling) -> bool: return c.whole).size()


func _on_cut(_c: LineCoupling) -> void:
	if phase not in [1, 2] or not is_instance_valid(director):
		return
	var left := whole_lines()
	if left > 0:
		bar.say("%d LINE%s LEFT" % [left, "" if left == 1 else "S"])
		return
	_reconnect = reconnect_time if phase == 1 else reconnect_time_2
	director.set_fed(false)
	director.stagger(3.4)
	bar.say("AEGIS DOWN")
	if not _hinted:
		_hinted = true
		StoryCaption.say(get_tree(), ["SHIRANE: They were calm. Why would you take that from them?"])


func _hook_up_lines() -> void:
	for c in couplings:
		c.hook_up()
	director.set_fed(true)
	Sfx.play(&"overcharge")
	bar.say("LINES RECONNECTED")


func _on_hooked_up() -> void:
	phase = 2
	phase_changed.emit(2)
	_hook_up_lines()
	_strike_clock = 0.0
	StoryCaption.say(get_tree(), ["SHIRANE: You think I wouldn't lie down in one of these myself? Watch."])
	for x: float in [arena_left + 70.0, arena_right - 70.0]:
		var o := ORDERLY_SCENE.instantiate() as Enemy
		o.position = Vector2(x, floor_y)
		o.sight_range = 900.0
		o.xp_reward = 10
		o.credit_reward = 0
		o.tint = Color(1.15, 1.2, 1.3)
		get_parent().add_child(o)
		_orderlies.append(o)


func _physics_process(delta: float) -> void:
	super(delta)
	if phase not in [1, 2] or not is_instance_valid(director):
		return
	if whole_lines() == 0 and director.state != Enemy.State.DEAD:
		_reconnect -= delta
		if _reconnect <= 0.0 and director.state != Enemy.State.STAGGER:
			_hook_up_lines()
	if phase == 2:
		_run_strikes(delta)
	queue_redraw()


## Three threads come down: one where the hero is, one to each side. Stand between them.
func _run_strikes(delta: float) -> void:
	_strike_clock += delta
	if _strikes.is_empty():
		if _strike_clock >= strike_interval and hero:
			_strike_clock = 0.0
			for dx: float in [-130.0, 0.0, 130.0]:
				var x := hero.global_position.x + dx
				if x > arena_left + 20.0 and x < arena_right - 20.0:
					_strikes.append(x)
	elif _strike_clock >= AIM_TIME:
		_strike_clock = 0.0
		for x in _strikes:
			RailBeam.fire(get_parent(), Vector2(x, floor_y - ceiling_height + 4.0), Vector2.DOWN, ceiling_height, null, 12, VIOLET)
		_strikes.clear()


func _on_director_defeated(_e: Node) -> void:
	phase = 3
	_strikes.clear()
	queue_redraw()
	bar.say("WARD ZERO UNGUARDED")
	for c in couplings:
		c.whole = false
	for o in _orderlies:
		if is_instance_valid(o) and o.state != Enemy.State.DEAD:
			o.passive = true
			o.stagger(2.0)
	StoryCaption.hush(get_tree())
	StoryCaption.say(get_tree(), [
		"SHIRANE: Who'll sit with them now? You have no idea how many there are.",
		"SAKURA: Two hundred and twelve, tonight. You wrote it down. You didn't write one name.",
		"SHIRANE: ...He told me names upset them.",
		"RENJI: There's a camera in every corner of this room. Where do the pictures go?",
		"SHIRANE: To him. Everything goes to him.",
	])
	await get_tree().create_timer(2.5, false).timeout
	bar.visible = false
	_open_arena()
	beaten.emit()


func _clear_fight() -> void:
	_take += 1
	for node in [director] + _orderlies + couplings:
		if is_instance_valid(node):
			node.queue_free()
	_orderlies.clear()
	couplings.clear()
	_strikes.clear()
	director = null
	StoryCaption.hush(get_tree())
	queue_redraw()


## Skip the fight (tests, or a save where it's done).
func mark_beaten() -> void:
	reset_fight()
	phase = 3


func _draw() -> void:
	var t := _strike_clock / AIM_TIME
	for x in _strikes:
		var top := Vector2(x, floor_y - ceiling_height) - global_position
		var end := Vector2(x, floor_y) - global_position
		draw_line(top, end, Color(VIOLET, 0.35 + 0.6 * t), 1.0 if t < 0.7 else 3.0)
		draw_rect(Rect2(end + Vector2(-14, -2), Vector2(28, 2)), Color(VIOLET, 0.9))
