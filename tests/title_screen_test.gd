extends Node
## Headless test for the title screen: intro skip, press start, menu
## navigation, New Game-only comic intro, and Cinder Ward loading.
## Run:  godot --headless --path . res://tests/title_screen_test.tscn

var failures: Array[String] = []


func _ready() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func tap(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame
	await get_tree().process_frame
	ev = ev.duplicate()
	ev.pressed = false
	Input.parse_input_event(ev)
	await get_tree().process_frame


func pad_button(button: JoyButton) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame
	ev = ev.duplicate()
	ev.pressed = false
	Input.parse_input_event(ev)
	await get_tree().process_frame


func wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout


func _run() -> void:
	print("Title screen test")
	var title: TitleScreen = load("res://scenes/ui/title_screen.tscn").instantiate()
	get_tree().root.add_child(title)
	# Make the title the current scene, so New Game replaces it and not this test.
	get_tree().current_scene = title
	await get_tree().process_frame
	check(title.state == TitleScreen.State.INTRO, "starts with the logo intro, before the story")

	await wait(0.2)
	await pad_button(JOY_BUTTON_A)
	check(title.state == TitleScreen.State.PRESS_START, "a button skips the logo intro")
	check(title.using_pad, "button prompts switch to the controller")

	await wait(0.3)
	await pad_button(JOY_BUTTON_START)
	check(title.state == TitleScreen.State.MENU, "start opens the menu")
	check(title.cursor == 0, "cursor starts on New Game")

	await wait(0.15)
	await tap(&"ui_down")
	check(TitleScreen.MENU[title.cursor] == &"options", "down skips Continue (no save yet)")
	await tap(&"ui_down")
	check(TitleScreen.MENU[title.cursor] == &"quit", "down again reaches Quit")
	await tap(&"ui_down")
	check(TitleScreen.MENU[title.cursor] == &"new_game", "menu wraps to New Game")
	await tap(&"ui_up")
	await tap(&"ui_up")
	check(TitleScreen.MENU[title.cursor] == &"options", "up moves back to Options")

	await tap(&"ui_accept")
	check(title.state == TitleScreen.State.OPTIONS, "accept opens Options")
	await wait(0.15)
	await tap(&"ui_down")
	var music_before: int = Settings.music_volume
	await tap(&"ui_left")
	check(Settings.music_volume == maxi(music_before - 1, 0), "left lowers music volume")
	await tap(&"ui_right")
	check(Settings.music_volume == music_before, "right raises it again")
	check(AudioServer.get_bus_index(&"Music") != -1 and AudioServer.get_bus_index(&"SFX") != -1, "Music and SFX buses exist")
	await tap(&"ui_cancel")
	check(title.state == TitleScreen.State.MENU, "back returns to the menu")

	await wait(0.15)
	title.choose(&"continue")
	check(title.state == TitleScreen.State.MENU, "Continue does nothing without a save")
	title.choose(&"new_game")
	check(title.state == TitleScreen.State.COMIC and title.comic_index == 0, "New Game starts the Renji mission comic")
	await pad_button(JOY_BUTTON_A)
	check(title.state == TitleScreen.State.COMIC and title.comic_index == 1, "A advances the mission panel")
	await wait(0.15)
	await pad_button(JOY_BUTTON_B)
	check(title.state == TitleScreen.State.LEAVING, "B skips the mission comic and starts the game")
	await wait(1.6)
	var scene := get_tree().current_scene
	check(scene != null and scene.scene_file_path == TitleScreen.NEW_GAME_SCENE, "New Game loads Cinder Ward")

	print("%d failure(s)" % failures.size())
	get_tree().quit(1 if failures.size() > 0 else 0)
