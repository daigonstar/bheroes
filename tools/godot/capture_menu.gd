extends SceneTree
## Saves screenshots of the pause menu pages, for reviewing the look without
## playing. Needs a real renderer (not --headless):
##   godot --path . --script res://tools/godot/capture_menu.gd -- out_dir

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir := args[0] if args.size() > 0 else "user://captures"
	DirAccess.make_dir_recursive_absolute(out_dir)
	var level: Node = load("res://scenes/levels/cinder_ward.tscn").instantiate()
	root.add_child(level)
	for f in 30:
		await process_frame
	var menu: PauseMenu = level.find_children("*", "PauseMenu", true, false)[0]
	menu.open()
	for i in menu.pages.size():
		menu.show_page(menu.pages[i])
		for f in 8:
			await process_frame
		var img := root.get_texture().get_image()
		img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
		img.save_png("%s/menu_%02d_%s.png" % [out_dir, i, menu.pages[i].title.to_lower()])
	menu.show_page(menu.system)
	for f in 8:
		await process_frame
	menu._on_system_chosen(&"controls")
	menu.controls.row = 5
	for f in 8:
		await process_frame
	var last := root.get_texture().get_image()
	last.resize(last.get_width() * 2, last.get_height() * 2, Image.INTERPOLATE_NEAREST)
	last.save_png("%s/menu_controls.png" % out_dir)
	quit()
