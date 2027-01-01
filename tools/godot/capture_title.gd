extends SceneTree
## Saves screenshots of the title screen (intro, press start, menu, options, controls)
## for reviewing it without playing. Needs a real renderer (add
## --resolution 1920x1080 for bigger pictures, and --fixed-fps 4 on a slow one):
##   godot --path . --rendering-driver opengl3 --script res://tools/godot/capture_title.gd -- out_dir

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://captures"
	DirAccess.make_dir_recursive_absolute(out)
	var title: Node = load("res://scenes/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	var t0 := Time.get_ticks_msec()
	for shot in [[2.6, "title_intro"], [4.0, "title_press_start"]]:
		while (Time.get_ticks_msec() - t0) / 1000.0 < shot[0]:
			await process_frame
		_save("%s/%s.png" % [out, shot[1]])
	title._set_state(title.State.MENU)
	await _frames(10)
	_save(out + "/title_menu.png")
	title.using_pad = true
	title._set_state(title.State.OPTIONS)
	await _frames(60)  # let the fade finish
	_save(out + "/title_options.png")
	title.open_controls()
	await _frames(10)
	_save(out + "/title_controls.png")
	title._controls.visible = false
	title.time = 50.0
	title._set_state(title.State.MENU)
	await _frames(10)
	_save(out + "/title_menu_later.png")
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(path: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(path)
