extends SceneTree
## Plays one cutscene and saves a picture of every line, for checking how it is
## staged without playing. Needs a real renderer (not --headless):
##   godot --path . --script res://tools/godot/capture_story.gd -- out_dir level.tscn NodeName [marks...]
## NodeName is a StoryScene in the stage or one of its areas. For a scene that a
## fight plays, give its file and place instead: res://scenes/story/volt_joins.tscn@9400,-620
## Marks are things that have happened already, e.g. sakura_joined volt_joined.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir := args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var party := root.get_node(^"Party")
	for mark in args.slice(3):
		if mark == "sakura_joined":
			party.call("join", &"sakura")
		else:
			party.call("mark", StringName(mark))
	var level: Node = load(args[1]).instantiate()
	root.add_child(level)
	current_scene = level
	var scene: Node2D
	if "@" in args[2]:
		scene = load(args[2].get_slice("@", 0)).instantiate()
		var at := args[2].get_slice("@", 1).split_floats(",")
		scene.position = Vector2(at[0], at[1])
		level.add_child(scene)
	else:
		scene = level.find_child(args[2], true, false)
	var hero: Node2D = level.get_node("Hero")
	hero.global_position = scene.global_position
	if level.has_method("area_at"):
		level.call("_enter_area", level.call("area_at", hero.global_position), hero.global_position)
	for i in 3:
		await process_frame
	if not scene.playing:
		scene.call("play", hero)
	var box := get_first_node_in_group(&"story_caption")
	var last := ""
	var shot := 0
	var since := 0.0
	while scene.playing:
		await create_timer(0.1).timeout
		since += 0.1
		var now: String = box._text if box._left > 0.0 else ""
		if (now != "" and now != last) or since > 1.5:
			since = 0.0
			last = now if now != "" else last
			await create_timer(0.35).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out_dir.path_join("%02d.png" % shot))
			shot += 1
			if now != "":
				box._left = 0.1
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join("%02d_after.png" % shot))
	quit()
