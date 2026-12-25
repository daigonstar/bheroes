extends SceneTree
## Saves a picture of the start, middle and end of every shot of a StoryFilm, for
## checking where its cameras are without playing. Needs a real renderer (not
## --headless):
##   godot --path . --script res://tools/godot/capture_film.gd -- out_dir res://scenes/story/prologue.tscn [ShotName...]

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	var film: Node = load(args[1]).instantiate()
	root.add_child(film)
	for shot: Node in film.get("shots"):
		if args.size() > 2 and not String(shot.name) in args.slice(2):
			continue
		for i in 3:
			await film.call("still", shot, 0.6 + shot.get("seconds") * i * 0.5)
			for frame in 2:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%02d_%s_%d.png" % [args[0], shot.get_index(), shot.name, i])
	film.queue_free()
	await process_frame
	quit()
