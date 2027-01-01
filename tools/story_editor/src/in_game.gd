extends SceneTree
## What the story editor app (tools/story_editor) asks the game to do. The app
## runs this by itself; you never need to.
##   ... --script in_game.gd -- play level.tscn target marks along
##   ... --script in_game.gd -- pictures level.tscn target folder x,y;x,y
## `target` is the scene's node in the stage ("Stage/Story/RelayTalk"), or a scene
## a fight plays and where ("scenes/story/volt_joins.tscn@9400,-620").
## No save slot is open, so nothing here can touch a saved game.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 5:
		_stop("not enough to go on")
		return
	var party := root.get_node(^"Party")
	(load("res://scripts/world/side/story_scene.gd") as GDScript).set("openings", false)
	if args[0] == "play":
		for mark in args[3].split(",", false):
			if mark.ends_with("_joined"):
				party.call("join", StringName(mark.trim_suffix("_joined")))
			else:
				party.call("mark", StringName(mark))
		if args[4] != "":
			var pair: Array[StringName] = [&"renji", StringName(args[4])]
			party.call("set_pair", pair)
	var packed := load(args[1]) as PackedScene
	if packed == null:
		_stop("there is no stage %s" % args[1])
		return
	var level: Node = packed.instantiate()
	root.add_child(level)
	current_scene = level
	var scene := _find(level, args[2])
	var hero := level.get_node_or_null(^"Hero") as Node2D
	if scene == null or hero == null:
		_stop("can't find %s in %s" % [args[2], args[1]])
		return
	scene.set("by_hand", true)
	hero.global_position = scene.global_position
	if level.has_method("area_at"):
		level.call("_enter_area", level.call("area_at", hero.global_position), hero.global_position)
	for i in 4:
		await process_frame
	if args[0] == "play":
		await create_timer(0.4).timeout
		await scene.call("play", hero)
		await create_timer(0.8).timeout
	else:
		await _pictures(level, scene, hero, args[3], args[4])
	quit()


func _find(level: Node, target: String) -> Node2D:
	if not "@" in target:
		return level.get_node_or_null(NodePath(target)) as Node2D
	var packed := load("res://" + target.get_slice("@", 0)) as PackedScene
	if packed == null:
		return null
	var scene := packed.instantiate() as Node2D
	var at := target.get_slice("@", 1).split_floats(",")
	scene.position = Vector2(at[0], at[1])
	level.add_child(scene)
	return scene


## The stage with nobody in it, once for each place the camera goes.
func _pictures(level: Node, scene: Node2D, hero: Node2D, folder: String, stops: String) -> void:
	var camera := get_first_node_in_group(&"game_camera") as Camera2D
	if camera == null:
		_stop("this stage has no camera")
		return
	var look := Node2D.new()
	level.add_child(look)
	camera.set("look_ahead", 0.0)
	camera.set("target", look)
	camera.position_smoothing_enabled = false
	var done: Array = []
	for stop in stops.split(";", false):
		var asked := stop.split_floats(",")
		look.global_position = scene.global_position + Vector2(asked[0], asked[1])
		camera.call("snap_to_target")
		for i in 6:
			_hide(level, hero)
			await process_frame
		await RenderingServer.frame_post_draw
		var middle := camera.get_screen_center_position() - scene.global_position
		var picture := root.get_texture().get_image()
		if picture.save_png(folder.path_join("%02d.png" % done.size())) != OK:
			_stop("can't write in %s" % folder)
			return
		done.append([asked[0], asked[1], middle.x, middle.y])
	FileAccess.open(folder.path_join("pictures.json"), FileAccess.WRITE).store_string(JSON.stringify(done))


func _hide(level: Node, hero: Node2D) -> void:
	hero.visible = false
	for enemy in get_nodes_in_group(&"enemy"):
		if enemy is CanvasItem:
			enemy.visible = false
	for ui in level.find_children("*", "CanvasLayer", true, false):
		if ui.name in [&"UI", &"HUD"]:
			ui.visible = false
	var people := level.get_node_or_null(^"People")
	if people:
		for npc in people.get_children():
			npc.set("away", true)


func _stop(why: String) -> void:
	printerr("story_editor: ", why)
	quit(1)
