extends SceneTree
## Saves screenshots of a level at a few hero positions, for reviewing the 3D
## set without playing. Needs a real renderer (not --headless):
##   godot --path . --script res://tools/godot/capture_level.gd -- out_dir x,y x,y ...
## Add a scene path after out_dir for a stage other than Cinder Ward.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir := args[0] if args.size() > 0 else "user://captures"
	DirAccess.make_dir_recursive_absolute(out_dir)
	var scene := "res://scenes/levels/cinder_ward.tscn"
	if args.size() > 1 and args[1].ends_with(".tscn"):
		scene = args[1]
		args.remove_at(1)
	var level: Node = load(scene).instantiate()
	root.add_child(level)
	var hero: Node2D = level.get_node("Hero")
	var spots := args.slice(1) if args.size() > 1 else PackedStringArray(["120,0"])
	var i := 0
	for spot in spots:
		var p := spot.split(",")
		hero.global_position = Vector2(p[0].to_float(), p[1].to_float())
		hero.velocity = Vector2.ZERO
		level.get_node("Camera").snap_to_target()
		for f in 40:
			await process_frame
		var img := root.get_texture().get_image()
		img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
		img.save_png("%s/shot_%02d.png" % [out_dir, i])
		i += 1
	quit()
