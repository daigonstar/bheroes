extends Node
## Changing the buttons: the Controls screen in the pause menu, driven with real
## key and controller events, what is kept between games, and the prompts.
##   godot --headless --path . --fixed-fps 60 res://tests/controls_test.tscn

const TRIES := 20  # presses to reach a row before the test gives up
const CFG := "user://controls_test.cfg"

var failures: Array[String] = []
var room: Node
var hero: HeroController
var menu: PauseMenu
var page: ControlsPage
var _before := ConfigFile.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	StoryScene.openings = false
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame


func send(event: InputEvent, down := true) -> void:
	if event is InputEventJoypadMotion:
		event.axis_value = signf(event.axis_value) * (1.0 if down else 0.0)
	else:
		event.pressed = down
	Input.parse_input_event(event)


func tap(event: InputEvent) -> void:
	send(event)
	await frames(3)
	send(event.duplicate(), false)
	await frames(3)


func key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	return e


func pad(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e


func click(button: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	return e


func trigger(axis: JoyAxis) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = 1.0
	return e


## Goes to a cell with the real menu buttons, picks it and presses the new one.
func give(action: StringName, slot: ButtonMap.Slot, event: InputEvent) -> void:
	await go_to(action, slot)
	await tap(key(KEY_ENTER))
	check(page.listening, "it waits for a new button for %s" % action)
	await tap(event)


func go_to(action: StringName, slot: ButtonMap.Slot) -> void:
	for i in TRIES:
		if page.row == ButtonMap.ACTIONS.find(action):
			break
		await tap(key(KEY_DOWN))
	for i in TRIES:
		if page.slot == slot:
			break
		await tap(key(KEY_RIGHT))


func has(action: StringName, event: InputEvent) -> bool:
	return InputMap.action_get_events(action).any(func(e: InputEvent) -> bool: return ButtonMap.code(e) == ButtonMap.code(event))


func _run() -> void:
	ButtonMap.save_to(_before)  # put back at the end
	ButtonMap.reset()
	check_defaults()
	room = load("res://scenes/rooms/test_room.tscn").instantiate()
	add_child(room)
	menu = room.find_children("*", "PauseMenu", true, false)[0]
	await frames(30)
	hero = room.get_node("Hero")
	page = menu.controls
	await check_screen()
	await check_play()
	check_kept()
	await check_menus_stay()
	await check_reset()
	menu.close()
	await frames(3)
	ButtonMap.load_from(_before)
	Settings.save_settings()
	DirAccess.remove_absolute(CFG)
	print("%d failure(s)" % failures.size())
	Music.stop()
	Sfx.stop_all()
	room.queue_free()
	await frames(4)
	get_tree().quit(1 if failures else 0)


func check_defaults() -> void:
	print("The defaults")
	var seen := {}
	var twice: Array[String] = []
	for action in ButtonMap.ACTIONS:
		check(ButtonMap.main_event(action, false) != null and ButtonMap.main_event(action, true) != null, "%s has a key and a controller button" % action)
		for event in InputMap.action_get_events(action):
			if seen.has(ButtonMap.code(event)):
				twice.append("%s on %s and %s" % [ButtonMap.code(event), seen[ButtonMap.code(event)], action])
			seen[ButtonMap.code(event)] = action
			var look := ButtonMap.glyph_of(event)
			if not ButtonMap._is_stick(event) and not ResourceLoader.exists("res://assets/ui/ui_glyphs/%s.png" % look[0]):
				check(false, "%s has a picture" % ButtonMap.code(event))
	check(twice.is_empty(), "no button does two things %s" % [twice])
	for look: Array in ButtonMap.BUTTONS.values() + ButtonMap.AXES.values():
		if not ResourceLoader.exists("res://assets/ui/ui_glyphs/%s.png" % look[0]):
			check(false, "%s has a picture" % look[1])


func check_screen() -> void:
	print("The screen")
	await tap(key(KEY_ESCAPE))
	menu.show_page(menu.system)
	for i in TRIES:
		if menu.system.rows()[menu.system.index] == &"controls":
			break
		await tap(key(KEY_DOWN))
	await tap(key(KEY_ENTER))
	check(page.visible and not menu.system.visible, "System > Controls opens it")

	await give(&"jump", ButtonMap.Slot.KEY, key(KEY_G))
	check(has(&"jump", key(KEY_G)) and not has(&"jump", key(KEY_SPACE)), "jump moves from Space to G")
	check(ButtonMap.word(&"jump", false) == "G", "and prompts say so")
	check(not page.listening and page.row == ButtonMap.ACTIONS.find(&"jump"), "the screen is back, on the same row")

	await give(&"dodge", ButtonMap.Slot.KEY, key(KEY_E))
	check(has(&"dodge", key(KEY_E)) and has(&"dash", key(KEY_SHIFT)) and not has(&"dash", key(KEY_E)), "a key that was taken swaps")

	await give(&"jump", ButtonMap.Slot.PAD, trigger(JOY_AXIS_TRIGGER_RIGHT))
	check(has(&"jump", trigger(JOY_AXIS_TRIGGER_RIGHT)) and has(&"dash", pad(JOY_BUTTON_A)), "RT and A swap")
	await give(&"guard", ButtonMap.Slot.KEY, click(MOUSE_BUTTON_MIDDLE))
	check(has(&"guard", click(MOUSE_BUTTON_MIDDLE)), "a mouse button works too")
	await give(&"map", ButtonMap.Slot.KEY_2, key(KEY_P))
	check(has(&"map", key(KEY_P)) and not has(&"pause", key(KEY_P)) and has(&"pause", key(KEY_ESCAPE)), "P can be taken from pause, Esc stays")

	await give(&"super", ButtonMap.Slot.KEY, key(KEY_ESCAPE))
	check(not page.listening and page.visible and has(&"super", key(KEY_R)), "Esc keeps the old one and stays on the screen")
	await give(&"super", ButtonMap.Slot.PAD, pad(JOY_BUTTON_START))
	check(not page.listening and has(&"super", trigger(JOY_AXIS_TRIGGER_LEFT)), "so does Start")
	await give(&"super", ButtonMap.Slot.PAD, key(KEY_T))
	check(page.listening and not has(&"super", key(KEY_T)), "a key does nothing in the controller column")
	await tap(key(KEY_ESCAPE))

	await go_to(&"attack_light", ButtonMap.Slot.KEY)
	await tap(key(KEY_R))
	check(not has(&"attack_light", click(MOUSE_BUTTON_LEFT)) and ButtonMap.word(&"attack_light", false) == "J", "R takes the first key off, the second moves up")
	await tap(key(KEY_R))
	check(has(&"attack_light", key(KEY_J)), "but never the last one")
	await give(&"jump", ButtonMap.Slot.KEY_2, key(KEY_J))
	check(ButtonMap.main_event(&"attack_light", false) == null and page._notice_bad, "an action left without a key says so")
	await give(&"attack_light", ButtonMap.Slot.KEY, click(MOUSE_BUTTON_LEFT))

	await tap(key(KEY_ESCAPE))
	check(menu.is_open and menu.system.visible and not page.visible, "Esc goes back to System")
	await tap(key(KEY_ESCAPE))
	await frames(3)
	check(not menu.is_open and not get_tree().paused, "and then to the game")


func check_play() -> void:
	print("In the game")
	await frames(20)
	await tap(key(KEY_SPACE))
	check(hero.is_on_floor(), "Space doesn't jump any more")
	send(key(KEY_G))
	await frames(6)
	check(not hero.is_on_floor(), "G does")
	send(key(KEY_G), false)
	await frames(90)
	send(trigger(JOY_AXIS_TRIGGER_RIGHT))
	await frames(6)
	check(not hero.is_on_floor(), "and so does RT")
	send(trigger(JOY_AXIS_TRIGGER_RIGHT), false)
	await frames(90)
	send(click(MOUSE_BUTTON_LEFT))
	await frames(3)
	check(hero.state == HeroController.State.ATTACK, "a click strikes")
	send(click(MOUSE_BUTTON_LEFT), false)
	await frames(60)


func check_kept() -> void:
	print("Kept between games")
	var cfg := ConfigFile.new()
	ButtonMap.save_to(cfg)
	check(not cfg.has_section_key("controls", "move_left"), "what wasn't changed isn't written down")
	cfg.save(CFG)
	ButtonMap.reset()
	check(has(&"jump", key(KEY_SPACE)), "reset brings Space back")
	cfg = ConfigFile.new()
	cfg.load(CFG)
	ButtonMap.load_from(cfg)
	check(has(&"jump", key(KEY_G)) and has(&"jump", trigger(JOY_AXIS_TRIGGER_RIGHT)) and has(&"dash", pad(JOY_BUTTON_A)), "the player's buttons come back")
	var bad := ConfigFile.new()
	bad.set_value("controls", "jump", "nonsense")
	bad.set_value("controls", "dash", PackedStringArray(["key x", "key %d" % KEY_ESCAPE, "axis 99 1"]))
	bad.set_value("controls", "guard", PackedStringArray(["key %d" % KEY_C, "", "button 9"]))
	ButtonMap.load_from(bad)
	check(has(&"jump", key(KEY_SPACE)) and not has(&"dash", key(KEY_ESCAPE)), "a damaged file does no harm")
	check(has(&"guard", key(KEY_C)) and not has(&"use_item", key(KEY_C)) and has(&"use_item", key(KEY_H)), "the player's key wins from a default")
	ButtonMap.load_from(cfg)


func check_menus_stay() -> void:
	print("Menus keep their own buttons")
	# The worst case: jump and dodge swapped on the controller, so B would be "yes".
	ButtonMap.assign(&"jump", ButtonMap.Slot.PAD, pad(JOY_BUTTON_B))
	await tap(pad(JOY_BUTTON_START))
	menu.show_page(menu.gear)
	await tap(pad(JOY_BUTTON_A))
	check(menu.gear.choosing, "A still chooses")
	await tap(pad(JOY_BUTTON_B))
	check(menu.is_open and not menu.gear.choosing, "B still goes back")


func check_reset() -> void:
	print("Put everything back")
	menu.show_page(menu.system)
	menu._on_system_chosen(&"controls")
	await frames(3)
	for i in TRIES:
		if page.row == ButtonMap.ACTIONS.size():
			break
		await tap(pad(JOY_BUTTON_DPAD_UP))
	await tap(pad(JOY_BUTTON_A))
	check(not ButtonMap.ACTIONS.any(ButtonMap.changed), "the last row resets all of it")
	await tap(pad(JOY_BUTTON_B))
