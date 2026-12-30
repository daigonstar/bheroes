class_name ClinicDirectorFight
extends StageBoss
## The fight in Ward Zero (Chapter 4c, "The cure"). Director Shirane's Aegis is
## fed by three lines over the cradles. Cut all three and she staggers; after a
## while her orderlies hook them up again. At half health she hooks herself to
## the line: two orderlies come in, and strikes start coming down from the
## ceiling where a violet thread shows first. If the party falls after that, it
## starts again from there. The patients in the cradles can't be hit.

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
## Said over her entrance, with stage directions (see StoryScene).
@export var meeting := PackedStringArray([
	"@camera 650 0 1.8", "@wait 1.2",
	"SHIRANE: You are in a recovery ward. Lower your voices.",
	"@camera 450 -60 1.4", "RENJI: Leave the cradles alone. It's the lines over them that feed her.",
	"@camera 300 0 1.0", "SAKURA: Three of them. Cut them all."])

var director: ClinicDirector
var couplings: Array[LineCoupling] = []

var _orderlies: Array[Enemy] = []
var _reconnect := 0.0
var _strike_clock := 0.0
var _pattern := -1
var _hinted := false


func _begin_fight() -> void:
	_hinted = false
	_pattern = -1
	director = DIRECTOR_SCENE.instantiate() as ClinicDirector
	director.position = Vector2(arena_right - 190.0, floor_y)
	director.facing = -1
	director.frozen = true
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


## At half health hooking herself up is the first thing she does.
func _pick_up() -> void:
	director.hp = floori(director.max_hp * part_health)


func _entrance() -> void:
	await scene.perform(meeting)


func _entrance_seconds() -> float:
	return seconds_to_play(meeting)


func _open_fight() -> void:
	director.frozen = false
	bar.show_boss(boss_title, boss_subtitle, director.max_hp, director.max_hp)
	bar.notch(PackedFloat32Array([0.5, 0.25]))
	watch(director)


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
	director.stagger(2.6)
	director.expose(2.6)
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
	reach(1, director.turns_at)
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
		o.supply_drop_mult = 3.0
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


## Violet threads show where the ceiling is about to strike. Three patterns take
## turns: one on the hero and one each side (stand between them), a comb across
## the ward (find a gap), and a sweep from wall to wall (roll through it). In her
## last stand they come sooner.
func _run_strikes(delta: float) -> void:
	_strike_clock += delta
	if _strike_clock < strike_interval * (0.75 if director.desperate else 1.0) or hero == null:
		return
	_strike_clock = 0.0
	_pattern = (_pattern + 1) % (3 if director.desperate else 2)
	match _pattern:
		0:
			for dx: float in [-130.0, 0.0, 130.0]:
				_strike(hero.global_position.x + dx, AIM_TIME)
		1:
			var x := arena_left + 40.0 + randf() * 60.0
			while x < arena_right - 20.0:
				_strike(x, AIM_TIME + 0.15)
				x += 118.0
		2:
			var from_left := hero.global_position.x > (arena_left + arena_right) / 2.0
			for i in 9:
				var at := (i + 0.5) / 9.0
				_strike(lerpf(arena_left, arena_right, at if from_left else 1.0 - at), 0.8 + i * 0.16)
			_strike_clock = -1.4


func _strike(x: float, after: float) -> void:
	if x > arena_left + 20.0 and x < arena_right - 20.0:
		StrikeLine.warn(get_parent(), Vector2(x, floor_y - ceiling_height + 4.0), Vector2.DOWN, ceiling_height,
			{"wait": after, "damage": 15, "bite": director.bite if director else 0.45, "color": VIOLET, "source": director})


func _on_director_defeated(_e: Node) -> void:
	phase = 3
	StrikeLine.clear(get_tree())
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
	for node in [director] + _orderlies + couplings:
		if is_instance_valid(node):
			node.queue_free()
	_orderlies.clear()
	couplings.clear()
	director = null
	StoryCaption.hush(get_tree(), true)


## Skip the fight (tests, or a save where it's done).
func mark_beaten() -> void:
	reset_fight()
	phase = 3
