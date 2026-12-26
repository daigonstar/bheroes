class_name ShepherdFight
extends StageBoss
## The fight on the Gate Steps (Sakura's side mission, "The Lamp at the Gate").
## The Shepherd comes up the stair for the Hollows on the terrace. While it has
## people on its rail, hits hardly touch it: cut them down. Cut the last one and
## it reels.
##
## At half health it takes Teo, and the fight stops for a scene: Sakura hammers
## on her own gate, and it stays shut. Nobody is ever lost: whoever is on the
## rail when the party falls is put back, and once Teo has been taken a defeat
## comes back to there. GateSteps sets this up.

const SHEPHERD_SCENE := preload("res://scenes/enemies/shepherd.tscn")
## The rail over the machine: how high, and how far back each hook sits.
const RAIL_HEIGHT := 150.0
const SLOTS: Array[float] = [34.0, 72.0, 110.0]

## Left when the machine is wrecked, for the quest step.
@export var mark_id: StringName = &""
@export var music: StringName = &"boss_shepherd"
## Said over its climb (see StoryScene). "@cue climb" starts it up the stair.
@export var meeting := PackedStringArray()
## Said when it takes Teo, at half health. "@cue take" is the moment it does.
@export var at_the_gate := PackedStringArray()
@export var wrecked := PackedStringArray()

var shepherd: Shepherd
var hooks: Array[ShepherdHook] = []
## The people on the terrace who can be taken, and the one it takes at half health.
var people: Array[Hollow] = []
var teo: Hollow

var _rail_side := -1.0
var _hinted := false
var _rail: Node2D
var _climb: Tween


func _begin_fight() -> void:
	_hinted = false
	if not scene.cue.is_connected(_on_cue):
		scene.cue.connect(_on_cue)
	shepherd = SHEPHERD_SCENE.instantiate() as Shepherd
	shepherd.position = Vector2(arena_left + 90.0, floor_y)
	shepherd.facing = 1
	shepherd.frozen = true
	get_parent().add_child(shepherd)
	shepherd.gathering.connect(_on_gathering)
	shepherd.reached_half.connect(_on_half)
	shepherd.defeated.connect(_on_defeated)
	_rail_side = -1.0
	_rail = Node2D.new()
	_rail.z_index = 2
	_rail.draw.connect(_draw_rail)
	shepherd.add_child(_rail)


## It already has Teo.
func _pick_up() -> void:
	phase = 2
	shepherd._past_half = true
	shepherd.hp = ceili(shepherd.max_hp * part_health)
	shepherd._gather_clock = 7.0
	if is_instance_valid(teo):
		_take_person(teo)


func _entrance() -> void:
	shepherd.visible = false
	await scene.perform(StoryCaption.for_crew(meeting))
	if _climb:
		_climb.kill()  # skipped halfway up
	if not is_instance_valid(shepherd):
		return
	shepherd.visible = true
	shepherd.visual.position = Vector2.ZERO
	_rail.position = Vector2.ZERO


func _entrance_seconds() -> float:
	return seconds_to_play(meeting)


func _on_cue(what: StringName) -> void:
	if not is_instance_valid(shepherd):
		return
	if what == &"climb":
		# Up the last flight, a step at a time.
		shepherd.visible = true
		var from := Vector2(-330, 150)
		shepherd.visual.position = from
		_rail.position = from
		var t := shepherd.create_tween()
		_climb = t
		for i in 6:
			var to := from * (1.0 - (i + 1) / 6.0)
			t.tween_property(shepherd.visual, ^"position", to, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(_rail, ^"position", to, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_callback(func() -> void:
				Sfx.play_at(&"land_hard", shepherd.global_position)
				GameFeel.shake(2.0, 0.15))
			t.tween_interval(0.12)
	elif what == &"reach":
		# Past everybody else, to stand over the smallest one.
		shepherd.facing = -1
		var x := teo.global_position.x - SLOTS[0] - 12.0
		if scene.skipped:
			shepherd.global_position.x = x
		else:
			shepherd.create_tween().tween_property(shepherd, ^"global_position:x", x, 1.3).set_trans(Tween.TRANS_SINE)
	elif what == &"take":
		_take_person(teo)
	elif what == &"run" and Party.in_pair(&"sakura"):
		_sakura_at_the_gate()
	elif what == &"hammer" and not scene.skipped:
		scene._act("SAKURA", &"light1")
		Sfx.play(&"guard_block")
		GameFeel.shake(2.0, 0.2)


## Whoever is leading, it's Sakura who runs for the gate.
func _sakura_at_the_gate() -> void:
	var gate := (arena_right - arena_left) * 0.61
	var leading := Party.lead and Party.lead.id == &"sakura"
	if leading:
		hero.global_position.x = arena_left + gate
		hero.visible = false
	if scene.skipped:
		return
	scene._put("SAKURA", "sakura", Vector2(gate + 210.0, 0), &"run", true)
	scene._walk("SAKURA", arena_left + gate, 300.0)


func _open_fight() -> void:
	shepherd.frozen = false
	bar.show_boss(boss_title, boss_subtitle, shepherd.max_hp, shepherd.max_hp)
	bar.notch(PackedFloat32Array([0.5, 0.25]))
	watch(shepherd)


func held() -> int:
	return hooks.filter(func(h: ShepherdHook) -> bool: return is_instance_valid(h) and h.holding()).size()


func _on_gathering() -> void:
	var free: Array[Hollow] = []
	for p in people:
		if is_instance_valid(p) and not hooks.any(func(h: ShepherdHook) -> bool: return is_instance_valid(h) and h.person == p):
			free.append(p)
	if free.is_empty() or held() >= (2 if phase == 1 else SLOTS.size()):
		return
	var x := shepherd.global_position.x
	free.sort_custom(func(a: Hollow, b: Hollow) -> bool: return absf(a.global_position.x - x) < absf(b.global_position.x - x))
	_take_person(free[0])
	if not _hinted:
		_hinted = true
		StoryCaption.say(get_tree(), StoryCaption.for_crew(["SHEPHERD: Thank you. Mind your feet.", "SAKURA: It's got somebody! Cut the hook, cut them down!"]))


func _take_person(who: Hollow) -> void:
	var hook := ShepherdHook.take(who, _rail_point(held()), get_parent())
	hook.cut.connect(_on_cut)
	hooks.append(hook)
	Sfx.play_at(&"ledge_grab", who.global_position)
	bar.say("%d ON THE RAIL" % held())
	_count()


func _on_cut(hook: ShepherdHook) -> void:
	hooks.erase(hook)
	_count()
	if phase not in [1, 2] or not is_instance_valid(shepherd) or shepherd.state == Enemy.State.DEAD:
		return
	if held() > 0:
		bar.say("%d ON THE RAIL" % held())
		return
	if not shepherd.frozen:
		shepherd.stagger(2.2)
		shepherd.expose(2.2)
	else:
		bar.say("RAIL EMPTY")


func _count() -> void:
	if is_instance_valid(shepherd):
		shepherd.carrying = held()
		shepherd.can_gather = held() < (2 if phase == 1 else SLOTS.size())


## Where hook number i runs, in the stage.
func _rail_point(i: int) -> Vector2:
	var at := shepherd.global_position + (_rail.position if is_instance_valid(_rail) else Vector2.ZERO)
	return at + Vector2(SLOTS[mini(i, SLOTS.size() - 1)] * _rail_side, -RAIL_HEIGHT)


func _physics_process(delta: float) -> void:
	super(delta)
	if not is_instance_valid(shepherd):
		return
	# The rail trails behind it, and swings round when it turns.
	_rail_side = move_toward(_rail_side, -float(shepherd.facing), delta * 3.0)
	var i := 0
	for h in hooks:
		if is_instance_valid(h):
			h.rail_point = _rail_point(i)
			i += 1
	_rail.visible = shepherd.visible and shepherd.state != Enemy.State.DEAD
	_rail.queue_redraw()


func _draw_rail() -> void:
	var dark := Color(0.09, 0.1, 0.16)
	var steel := Color(0.46, 0.53, 0.64)
	var end := Vector2((SLOTS[SLOTS.size() - 1] + 16.0) * _rail_side, -RAIL_HEIGHT)
	var foot := Vector2(-6.0 * _rail_side, -92)
	var top := Vector2(-6.0 * _rail_side, -RAIL_HEIGHT - 4.0)
	for pair: Array in [[foot, top, 9.0], [top, end, 8.0], [foot + Vector2(0, -26), end * Vector2(0.55, 1.0), 5.0]]:
		_rail.draw_line(pair[0], pair[1], dark, pair[2])
		_rail.draw_line(pair[0], pair[1], steel, pair[2] - 5.0)
	for s in SLOTS:
		_rail.draw_rect(Rect2(s * _rail_side - 5.0, -RAIL_HEIGHT - 5.0, 10, 10), dark)
	# A row of small lights, the way a bus has them. It means to be seen.
	for k in 6:
		_rail.draw_rect(Rect2(lerpf(top.x, end.x, (k + 0.5) / 6.0) - 1.0, -RAIL_HEIGHT - 8.0, 3, 3), Color(Shepherd.LAMP, 0.9 if (int(_song_time * 4.0) + k) % 3 else 0.35))
	_rail.draw_circle(top + Vector2(0, -7), 5.0, Shepherd.LAMP)
	_rail.draw_circle(top + Vector2(0, -7), 13.0, Color(Shepherd.LAMP, 0.18))


## Half health: it reaches past everybody else for the smallest one.
func _on_half() -> void:
	var take := _take
	clear_shots()
	for h in hooks.duplicate():
		if is_instance_valid(h):
			h.let_down()
	hooks.clear()
	phase = 2
	phase_changed.emit(2)
	scene.hold(hero)
	freeze_enemies(true)
	shepherd.current_move = null
	shepherd._enter(Enemy.State.IDLE)
	await scene.perform(StoryCaption.for_crew(at_the_gate))
	if take != _take:
		return
	scene.release()
	if is_instance_valid(teo) and held() == 0:
		_take_person(teo)
	_count()
	hero._invulnerable = 1.0
	shepherd._gather_clock = 7.0
	freeze_enemies(false)
	reach(1, 0.5)
	to_chorus(0.5)


func _on_defeated(_e: Node) -> void:
	phase = 3
	StrikeLine.clear(get_tree())
	bar.say("RAIL EMPTY")
	for h in hooks:
		if is_instance_valid(h):
			h.let_down()
	hooks.clear()
	StoryCaption.hush(get_tree())
	StoryCaption.say(get_tree(), StoryCaption.for_crew(wrecked))
	Party.mark(mark_id)
	await get_tree().create_timer(2.5, false).timeout
	bar.visible = false
	_open_arena()
	beaten.emit()


func _clear_fight() -> void:
	for h in hooks:
		if is_instance_valid(h):
			h.let_down(true)
	hooks.clear()
	if is_instance_valid(shepherd):
		shepherd.queue_free()
	shepherd = null
	StoryCaption.hush(get_tree(), true)
