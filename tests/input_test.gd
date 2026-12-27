extends Node
## The real buttons, through the input map: RT works for every hero, also while
## Shift is stuck down or the trigger doesn't spring all the way back.
##   godot --headless --path . --fixed-fps 60 res://tests/input_test.tscn

var failures: Array[String] = []
var room: Node
var hero: HeroController


func _ready() -> void:
	StoryScene.openings = false
	_run.call_deferred()


## One step of the game. The freeze when a hit lands runs on the real clock, so a
## fast computer can fit dozens of frames into it: those don't count.
func step() -> void:
	await get_tree().physics_frame
	while GameFeel.is_frozen():
		await get_tree().physics_frame


func frames(n: int) -> void:
	for i in n:
		await step()


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func trigger(value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = JOY_AXIS_TRIGGER_RIGHT
	e.axis_value = value
	Input.parse_input_event(e)


func key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)


## Pulls RT and lets it go to `rest`. Returns how many times the dash move started.
func pull(rest := 0.0) -> int:
	var count := 0
	var before := false
	for i in 90:
		if i < 4:
			trigger([0.35, 0.6, 0.85, 1.0][i])
		elif i == 12:
			trigger(rest)
		await step()
		var on := hero.state in [HeroController.State.DASH, HeroController.State.ATTACK]
		if on and not before:
			count += 1
		before = on
	return count


func _run() -> void:
	for id: StringName in [&"sakura", &"kuro", &"volt"]:
		Party.join(id)
	room = load("res://scenes/rooms/test_room.tscn").instantiate()
	add_child(room)
	await frames(30)
	hero = room.get_node("Hero")
	check(hero.input is LocalInput, "the hero listens to the real buttons")
	var start := hero.global_position
	for id: StringName in [&"renji", &"sakura", &"kuro", &"volt"]:
		hero.apply_hero(Party.get_hero(id))
		hero.global_position = start
		await frames(50)
		check(await pull() == 1, "%s: one pull of RT, one move" % id)
		key(KEY_SHIFT, true)
		await frames(90)
		check(await pull() == 1 and await pull() == 1, "%s: RT works while Shift is stuck down" % id)
		key(KEY_SHIFT, false)
		hero.global_position = start
		await frames(30)
		await pull(0.4)
		check(await pull(0.4) == 1 and await pull(0.4) == 1, "%s: RT works when the trigger rests at 0.4" % id)
		trigger(0.0)
		await frames(30)
	key(KEY_SHIFT, true)
	var held := 0
	for i in 150:
		await get_tree().physics_frame
		held += 1 if hero.input.just_pressed(&"dash") else 0
	key(KEY_SHIFT, false)
	check(held == 1, "holding a key counts once (%d)" % held)
	# Pulled during a cutscene and still held when it ends.
	var mine := hero.input
	hero.input = HeroInput.new()
	trigger(1.0)
	await frames(10)
	hero.input = mine
	await frames(10)
	check(hero.state == HeroController.State.MOVE, "a trigger held through a cutscene does nothing by itself")
	trigger(0.0)
	await frames(5)
	check(await pull() == 1, "...and the next pull works")
	print("%d failure(s)" % failures.size())
	Music.stop()
	Sfx.stop_all()
	room.queue_free()
	await frames(4)
	get_tree().quit(1 if failures else 0)
