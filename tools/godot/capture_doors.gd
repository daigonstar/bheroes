extends SceneTree
## Photographs every door and way out in a ward with the hero standing at it, so
## you can check that each one is right behind them and joined to the floor.
## Needs a real renderer (not --headless):
##   godot --path . --fixed-fps 60 --script res://tools/godot/capture_doors.gd -- ward7 /tmp/doors
## The .txt file beside the pictures says which door each number is.

func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var ward := a[0]
	var out := a[1]
	var level: Node = load("res://scenes/levels/%s.tscn" % ward).instantiate()
	root.add_child(level)
	await process_frame
	for n in level.find_children("*", "", true, false):
		if n.is_in_group("cinder_enemy"):
			n.queue_free()
		elif n.get_script() and n.get_script().get_global_name() in [&"StoryBeat", &"StoryScene", &"AmbushArena", &"QuestFight"]:
			n.queue_free()
	level.get_node("UI").visible = false
	level.get_node("Rain").visible = false
	var hero: Node2D = level.get_node("Hero")
	for n in level.get_children():
		if n.has_method("mark_beaten"): n.process_mode = Node.PROCESS_MODE_DISABLED
	var list: Array = []
	for g in ["cinder_door", "ward_door"]:
		for d in get_nodes_in_group(g):
			if level.is_ancestor_of(d): list.append(d)
	DirAccess.make_dir_recursive_absolute(out)
	var f := FileAccess.open("%s/%s.txt" % [out, ward], FileAccess.WRITE)
	var i := 0
	for d in list:
		if not is_instance_valid(d): continue
		var p: Vector2 = d.global_position
		hero.global_position = p
		hero.velocity = Vector2.ZERO
		level.call("_enter_area", level.call("area_at", p), p)
		if level.call("area_at", p) == null:
			var ib = d.get("interior_bounds")
			if ib is Rect2 and ib.size != Vector2.ZERO:
				var c = level.get_node("Camera")
				c.limit_left = int(ib.position.x); c.limit_right = int(ib.end.x); c.limit_top = int(ib.position.y); c.limit_bottom = int(ib.end.y)
			else:
				level.call("_restore_camera_bounds")
		var cc: Node = level.get_node("Camera")
		cc.set("target", hero)
		hero.visible = true
		cc.call("snap_to_target")
		RenderingServer.render_loop_enabled = false  # needs --fixed-fps
		for k in 14:
			hero.velocity = Vector2.ZERO
			if k == 11: RenderingServer.render_loop_enabled = true
			await process_frame
		var img := root.get_texture().get_image()
		img.save_png("%s/%s_%02d.png" % [out, ward, i])
		var cam: Vector2 = level.get_node("Camera").get_screen_center_position()
		f.store_line("%02d|%s|%s|%s|%s|%s|hero %s|cam %s" % [i, level.get_path_to(d), d.get("style"), p, d.get("inside_building"), d.get("label") if d.get("label") else d.get("prompt"), hero.global_position, cam])
		i += 1
	quit()
