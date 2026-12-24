extends Node
## Saves screenshots of every pause-menu page and inventory tab (windowed run).
##   godot --path . res://tools/capture/menu_capture.tscn -- <out_dir>

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "user://menu_capture"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	if args.size() > 1:
		var f := FontFile.new()
		f.load_dynamic_font(args[1])
		f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		f.hinting = TextServer.HINTING_NONE
		f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		ThemeDB.get_project_theme().default_font = f
	Party.start_over()
	for f in DirAccess.get_files_at("res://data/items"):
		if f.ends_with(".tres"):
			Party.give(StringName(f.get_basename()), false)
	for id in Party.materials:
		Party.add_material(id, 3)
	for id in Party.consumables:
		Party.add_supply(id, 3)
	var layer := CanvasLayer.new()
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.12, 0.2)
	bg.size = Vector2(640, 360)
	layer.add_child(bg)
	var menu := PauseMenu.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(menu)
	await get_tree().process_frame
	menu.open()
	for p in menu.pages.size():
		menu.show_page(menu.pages[p])
		if menu.pages[p] == menu.inventory:
			for t in InventoryPage.TAB_NAMES.size():
				menu.inventory.show_tab(t)
				await _shot("%s/inv_%d.png" % [out, t])
		else:
			await _shot("%s/page_%d.png" % [out, p])
	get_tree().quit()


func _shot(path: String) -> void:
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
